class_name CatalogCraftUpgradesPack
extends RefCounted

## 12 новых постоянных улучшений (upgrade_*) + 36 рецептов крафта:
## ковка оружия и противоядной брони (Часть 2), кирок и топоров (Часть 3),
## переплавка новых руд (Часть 4) и создание улучшений на станциях Олега, Тома и Анны.

const PACK_NAME: String = "upgrades_12"

## Постоянные бонусы от новых улучшений (сохраняются в сейв через save_data/load_data).
static var applied_upgrades: Dictionary = {
	"damage": 0,
	"defense": 0,
	"max_hp": 0,
	"attack_speed_pct": 0,
	"lifesteal_pct": 0,
	"poison_resist": 0.0,
	"poison_chance_add": 0.0,
	"mining_yield_bonus": 0,
	"wood_yield_bonus": 0,
	"rare_ore_chance": 0.0,
}

## 12 новых постоянных улучшений (применяются из сумки).
const UPGRADE_EFFECTS: Dictionary = {
	"upgrade_copper_rivets": {"defense": 3},
	"upgrade_venom_edge": {"damage": 4, "poison_chance_add": 0.15},
	"upgrade_antivenom_lining": {"defense": 4, "poison_resist": 0.15},
	"upgrade_chromite_temper": {"defense": 7},
	"upgrade_cobalt_balance": {"damage": 7, "attack_speed_pct": 6},
	"upgrade_silver_rune": {"damage": 9, "lifesteal_pct": 4},
	"upgrade_tungsten_core": {"damage": 11},
	"upgrade_titan_plates": {"defense": 10, "max_hp": 25},
	"upgrade_miner_grip": {"mining_yield_bonus": 1},
	"upgrade_lumber_wedge": {"wood_yield_bonus": 1},
	"upgrade_geologist_lens": {"rare_ore_chance": 0.12},
	"upgrade_alchemist_filter": {"poison_resist": 0.20, "max_hp": 15},
}

## 36 рецептов крафта по станциям (forge / workbench / alchemy).
## Инвариант экономики: для всех рецептов sell_price(result) < sum(price(ingredients)).
const RECIPES: Dictionary = {
	# --- ПЕРЕПЛАВКА И ПЕРЕРАБОТКА РУД (Кузня Олега — forge) ---
	"smelt_bog_to_ore": {"station": "forge", "result": "ore", "count": 1,
		"ingredients": {"ore_bog_iron": 2, "ore_brown_coal": 1}},
	"smelt_copper_to_ore": {"station": "forge", "result": "ore", "count": 1,
		"ingredients": {"ore_native_copper": 1, "ore_limonite": 1}},
	"smelt_quartz_to_gold": {"station": "forge", "result": "gold_ore", "count": 1,
		"ingredients": {"ore_quartz_gold": 1, "ore_stone_coal": 2}},
	"smelt_electrum_to_gold": {"station": "forge", "result": "gold_ore", "count": 2,
		"ingredients": {"ore_electrum_rich": 2, "ore_anthracite": 1}},

	# --- КОВКА НОВОГО ОРУЖИЯ (forge / workbench) ---
	"craft_wpn_oak_club": {"station": "workbench", "result": "wpn_oak_club", "count": 1,
		"ingredients": {"wood": 6, "stone": 2}},
	"craft_wpn_thorn_knife": {"station": "workbench", "result": "wpn_thorn_knife", "count": 1,
		"ingredients": {"ore_bog_iron": 3, "herb": 3, "wood": 2}},
	"craft_wpn_copper_spear": {"station": "forge", "result": "wpn_copper_spear", "count": 1,
		"ingredients": {"ore_native_copper": 4, "ore_cassiterite": 2, "wood": 4}},
	"craft_wpn_viper_dagger": {"station": "forge", "result": "wpn_viper_dagger", "count": 1,
		"ingredients": {"ore_chalcopyrite": 4, "crawler_gland": 3, "ore_native_sulfur": 2}},
	"craft_wpn_silver_shortblade": {"station": "forge", "result": "wpn_silver_shortblade", "count": 1,
		"ingredients": {"ore_native_silver": 4, "ore_stone_coal": 4, "leather": 2}},
	"craft_wpn_cobalt_broadsword": {"station": "forge", "result": "wpn_cobalt_broadsword", "count": 1,
		"ingredients": {"ore_cobaltite": 6, "ore_blue_cobalt": 3, "ore_anthracite": 2}},
	"craft_wpn_venom_scimitar": {"station": "forge", "result": "wpn_venom_scimitar", "count": 1,
		"ingredients": {"ore_wolframite": 8, "ore_cinnabar_mild": 6, "crawler_gland": 6, "crystal": 4}},

	# --- КРАФТ НОВОЙ И ПРОТИВОЯДНОЙ БРОНИ (forge / workbench / alchemy) ---
	"craft_arm_herb_mask": {"station": "alchemy", "result": "arm_herb_mask", "count": 1,
		"ingredients": {"leather": 2, "herb": 5, "ore_calamine": 1}},
	"craft_arm_copper_brigandine": {"station": "forge", "result": "arm_copper_brigandine", "count": 1,
		"ingredients": {"ore_native_copper": 5, "leather": 4, "ore_stone_coal": 2}},
	"craft_arm_crawler_carapace": {"station": "workbench", "result": "arm_crawler_carapace", "count": 1,
		"ingredients": {"crawler_gland": 5, "leather": 6, "ore_ash_iron": 6, "ore_alum_shale": 2}},
	"craft_arm_cobalt_cuirass": {"station": "forge", "result": "arm_cobalt_cuirass", "count": 1,
		"ingredients": {"ore_cobaltite": 6, "ore_chromite": 4, "ore_anthracite": 3}},
	"craft_arm_plague_mask": {"station": "alchemy", "result": "arm_plague_doctor_mask", "count": 1,
		"ingredients": {"ore_cinnabar_mild": 6, "ore_native_silver": 4, "herb": 10, "crystal": 6}},
	"craft_arm_alchemist_coat": {"station": "alchemy", "result": "arm_alchemist_coat", "count": 1,
		"ingredients": {"ore_cinnabar_mild": 8, "ore_electrum_rich": 3, "leather": 10, "crystal": 4}},

	# --- КРАФТ КИРОК И ТОПОРОВ (forge / workbench) ---
	"craft_pick_copper": {"station": "forge", "result": "pick_copper", "count": 1,
		"ingredients": {"ore_native_copper": 4, "wood": 4, "stone": 4}},
	"craft_pick_bronze_heavy": {"station": "forge", "result": "pick_bronze_heavy", "count": 1,
		"ingredients": {"ore_chalcopyrite": 4, "ore_cassiterite": 3, "wood": 5}},
	"craft_pick_silver_vein": {"station": "forge", "result": "pick_silver_vein", "count": 1,
		"ingredients": {"ore_native_silver": 3, "ore_stone_coal": 4, "wood": 5}},
	"craft_pick_cobalt": {"station": "forge", "result": "pick_cobalt", "count": 1,
		"ingredients": {"ore_cobaltite": 5, "ore_ilmenite": 3, "ore_anthracite": 2}},
	"craft_axe_copper_broad": {"station": "workbench", "result": "axe_copper_broad", "count": 1,
		"ingredients": {"ore_native_copper": 4, "ore_limonite": 2, "wood": 6}},
	"craft_axe_bronze_feller": {"station": "workbench", "result": "axe_bronze_feller", "count": 1,
		"ingredients": {"ore_chalcopyrite": 4, "ore_cassiterite": 3, "wood": 5}},
	"craft_axe_iron_double": {"station": "forge", "result": "axe_iron_double", "count": 1,
		"ingredients": {"ore_dense_iron": 5, "ore_pyrolusite": 3, "wood": 5}},
	"craft_axe_cobalt_feller": {"station": "forge", "result": "axe_cobalt_feller", "count": 1,
		"ingredients": {"ore_cobaltite": 6, "ore_chromite": 4, "ore_anthracite": 2}},

	# --- КРАФТ 12 ПОСТОЯННЫХ УЛУЧШЕНИЙ (forge / workbench / alchemy) ---
	"craft_upg_copper_rivets": {"station": "forge", "result": "upgrade_copper_rivets", "count": 1,
		"ingredients": {"ore_native_copper": 3, "ore_cassiterite": 2}},
	"craft_upg_venom_edge": {"station": "alchemy", "result": "upgrade_venom_edge", "count": 1,
		"ingredients": {"ore_native_sulfur": 3, "crawler_gland": 3, "ore_cinnabar_mild": 1}},
	"craft_upg_antivenom_lining": {"station": "alchemy", "result": "upgrade_antivenom_lining", "count": 1,
		"ingredients": {"ore_calamine": 3, "ore_alum_shale": 3, "herb": 6}},
	"craft_upg_chromite_temper": {"station": "forge", "result": "upgrade_chromite_temper", "count": 1,
		"ingredients": {"ore_chromite": 3, "ore_pyrolusite": 2, "ore_anthracite": 1}},
	"craft_upg_cobalt_balance": {"station": "forge", "result": "upgrade_cobalt_balance", "count": 1,
		"ingredients": {"ore_cobaltite": 4, "ore_pentlandite": 2, "ore_anthracite": 2}},
	"craft_upg_silver_rune": {"station": "forge", "result": "upgrade_silver_rune", "count": 1,
		"ingredients": {"ore_native_silver": 4, "ore_electrum_pale": 2}},
	"craft_upg_tungsten_core": {"station": "forge", "result": "upgrade_tungsten_core", "count": 1,
		"ingredients": {"ore_wolframite": 4, "ore_ferberite": 2}},
	"craft_upg_titan_plates": {"station": "forge", "result": "upgrade_titan_plates", "count": 1,
		"ingredients": {"ore_ilmenite": 4, "ore_rutile_ore": 3, "ore_light_titan": 1}},
	"craft_upg_miner_grip": {"station": "workbench", "result": "upgrade_miner_grip", "count": 1,
		"ingredients": {"ore_dense_iron": 4, "ore_stone_coal": 4, "leather": 3}},
	"craft_upg_lumber_wedge": {"station": "workbench", "result": "upgrade_lumber_wedge", "count": 1,
		"ingredients": {"ore_ash_iron": 4, "ore_manganite": 3, "wood": 6}},
	"craft_upg_geologist_lens": {"station": "workbench", "result": "upgrade_geologist_lens", "count": 1,
		"ingredients": {"ore_quartz_gold": 3, "ore_bismuth_raw": 2}},
	"craft_upg_alchemist_filter": {"station": "alchemy", "result": "upgrade_alchemist_filter", "count": 1,
		"ingredients": {"ore_cinnabar_mild": 3, "ore_antimony_stibnite": 3, "herb": 6}},
}


static func register(inventory: Node) -> Dictionary:
	return ItemCatalogCore.register_pack(PACK_NAME, build_upgrade_items(), inventory)


static func build_upgrade_items() -> Array[Dictionary]:
	return [
		_u("upgrade_copper_rivets", "Медные заклёпки брони", 90, 1, {"defense": 3},
			"Постоянное улучшение: +3 к защите навсегда. Применить из сумки."),
		_u("upgrade_venom_edge", "Ядовитая заточка", 160, 2, {"damage": 4},
			"Постоянное улучшение: +4 к урону и +15% шанса отравить врага. Применить из сумки.",
			Color(0.42, 0.94, 0.40)),
		_u("upgrade_antivenom_lining", "Противоядная подкладка", 180, 2, {"defense": 4},
			"Постоянное улучшение: +4 к защите и +15% сопротивления яду. Применить из сумки.",
			Color(0.46, 0.92, 0.56)),
		_u("upgrade_chromite_temper", "Хромовая закалка", 240, 2, {"defense": 7},
			"Постоянное улучшение: +7 к защите навсегда. Применить из сумки."),
		_u("upgrade_cobalt_balance", "Кобальтовый противовес", 320, 3, {"damage": 7, "attack_speed_pct": 6},
			"Постоянное улучшение: +7 к урону и +6% к скорости атаки. Применить из сумки."),
		_u("upgrade_silver_rune", "Серебряная руна клинка", 380, 3, {"damage": 9, "lifesteal_pct": 4},
			"Постоянное улучшение: +9 к урону и +4% вампиризма. Применить из сумки."),
		_u("upgrade_tungsten_core", "Вольфрамовый сердечник", 480, 3, {"damage": 11},
			"Постоянное улучшение: +11 к урону навсегда. Применить из сумки."),
		_u("upgrade_titan_plates", "Титановые пластины", 520, 3, {"defense": 10, "max_hp": 25},
			"Постоянное улучшение: +10 к защите и +25 к макс. HP навсегда. Применить из сумки."),
		_u("upgrade_miner_grip", "Усиленная рукоять кирки", 220, 2, {},
			"Постоянное улучшение: +1 к добыче руды из богатых жил навсегда. Применить из сумки."),
		_u("upgrade_lumber_wedge", "Стальной клин лесоруба", 210, 2, {},
			"Постоянное улучшение: +1 к добыче древесины с каждого дерева навсегда. Применить из сумки."),
		_u("upgrade_geologist_lens", "Линза рудознатца", 340, 3, {},
			"Постоянное улучшение: +12% шанса найти редкую руду в шахте. Применить из сумки."),
		_u("upgrade_alchemist_filter", "Алхимический фильтр", 360, 3, {"max_hp": 15},
			"Постоянное улучшение: +20% сопротивления яду и +15 к макс. HP. Применить из сумки.",
			Color(0.38, 0.96, 0.50)),
	]


static func _u(id: String, title: String, price: int, tier: int, stats: Dictionary, desc: String, tint: Color = Color(-1.0, 0.0, 0.0, 0.0)) -> Dictionary:
	var rec: Dictionary = {
		"id": id,
		"name": title,
		"kind": "resource",
		"slot": "",
		"category": "upgrade",
		"icon_key": "misc",
		"tier": tier,
		"price": price,
		"stats": stats,
		"desc": desc,
	}
	if tint.r >= 0.0:
		rec["tint"] = tint
	return rec


static func recipes_for_station(station: String) -> Array[String]:
	var out: Array[String] = []
	for rid_var: Variant in RECIPES.keys():
		var rid: String = String(rid_var)
		if String(RECIPES[rid]["station"]) == station:
			out.append(rid)
	return out


static func can_craft(recipe_id: String, inventory: Node) -> Dictionary:
	if not RECIPES.has(recipe_id) or inventory == null:
		return {"ok": false, "reason": "Неизвестный рецепт."}
	var rec: Dictionary = RECIPES[recipe_id]
	var missing: Array[String] = []
	for ing_var: Variant in Dictionary(rec["ingredients"]).keys():
		var ing_id: String = String(ing_var)
		var need: int = int(rec["ingredients"][ing_var])
		var have: int = int(inventory.get_count(ing_id))
		if have < need:
			var iname: String = String(inventory.get_item_info(ing_id).get("name", ing_id))
			missing.append("%s %d/%d" % [iname, have, need])
	if not missing.is_empty():
		return {"ok": false, "reason": "Не хватает: " + ", ".join(missing)}
	return {"ok": true, "reason": ""}


## Атомарный крафт нового рецепта (снятие сырья + выдача результата).
static func craft(recipe_id: String, inventory: Node) -> Dictionary:
	var chk: Dictionary = can_craft(recipe_id, inventory)
	if not bool(chk["ok"]):
		return chk
	var rec: Dictionary = RECIPES[recipe_id]
	for ing_var: Variant in Dictionary(rec["ingredients"]).keys():
		inventory.remove_item(String(ing_var), int(rec["ingredients"][ing_var]))
	var res_id: String = String(rec["result"])
	var qty: int = int(rec.get("count", 1))
	inventory.add_item(res_id, qty)
	Events.craft_completed.emit(recipe_id, StringName(String(rec["station"])), {"ok": true, "result_id": res_id, "count": qty})
	return {"ok": true, "result_id": res_id, "count": qty}


## Применение одного из 12 новых постоянных улучшений из сумки.
static func try_apply_upgrade_item(game: Node, item_id: String) -> bool:
	if not UPGRADE_EFFECTS.has(item_id) or Inventory.get_count(item_id) < 1:
		return false
	var fx: Dictionary = UPGRADE_EFFECTS[item_id]
	for k_var: Variant in fx.keys():
		var k: String = String(k_var)
		if applied_upgrades.has(k):
			applied_upgrades[k] = applied_upgrades[k] + fx[k_var]
	# Боевые статы сразу зеркалим в main.upgrade_bonuses, чтобы get_player_damage/defense видели их мгновенно.
	if game != null and game.get("upgrade_bonuses") is Dictionary:
		var ub: Dictionary = game.get("upgrade_bonuses")
		for base_k: String in ["damage", "defense", "lifesteal_pct", "attack_speed_pct"]:
			if fx.has(base_k):
				ub[base_k] = int(ub.get(base_k, 0)) + int(fx[base_k])
	Inventory.remove_item(item_id, 1)
	Events.item_used.emit(item_id)
	if game != null:
		if fx.has("max_hp") and game.has_method("_recalc_stats"):
			game._recalc_stats(false)
		var iname: String = String(Inventory.get_item_info(item_id).get("name", item_id))
		if game.has_method("show_message"):
			game.show_message("Улучшение применено: %s!" % iname)
		var hud_n: Node = game.get("hud") as Node
		if hud_n != null and hud_n.has_method("refresh"):
			hud_n.refresh()
	return true


static func get_upgrade_int(key: String) -> int:
	return int(applied_upgrades.get(key, 0))


static func get_upgrade_float(key: String) -> float:
	return float(applied_upgrades.get(key, 0.0))


static func save_data() -> Dictionary:
	return applied_upgrades.duplicate()


static func load_data(data: Dictionary) -> void:
	for k_var: Variant in applied_upgrades.keys():
		var k: String = String(k_var)
		if data.has(k):
			applied_upgrades[k] = data[k]
		else:
			applied_upgrades[k] = 0.0 if typeof(applied_upgrades[k]) == TYPE_FLOAT else 0
