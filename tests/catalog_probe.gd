extends Node
## Проба каталога (заход 2026-12-07): регистрация ч.2–5 + улучшения + зелья,
## валидатор, отсутствие эксплойтов в рецептах, все id на месте, рука/кирка.
## Запуск: godot --headless --path . res://tests/catalog_probe.tscn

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


func _spawn_main() -> Node:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var m = packed.instantiate()
	add_child(m)
	return m


func _run() -> void:
	var m := _spawn_main()
	await _wait(5)

	# 1) Счётчики регистрации по пакам.
	check(ItemCatalogCore.get_ids_by_category("weapon").size() == 30, "catalog: 30 оружий ч.2")
	check(ItemCatalogCore.get_ids_by_category("armor_helmet").size() == 10, "catalog: 10 шлемов ч.2")
	check(ItemCatalogCore.get_ids_by_category("armor_chest").size() == 10, "catalog: 10 нагрудников ч.2")
	check(ItemCatalogCore.get_ids_by_category("armor_shield").size() == 10, "catalog: 10 щитов ч.2")
	check(ItemCatalogCore.get_ids_by_category("pickaxe").size() == 41, "catalog: 41 кирка ч.3+ч.5")
	check(ItemCatalogCore.get_ids_by_category("axe").size() == 61, "catalog: 61 топор ч.3+ч.5")
	check(ItemCatalogCore.get_ids_by_category("ore").size() == 200, "catalog: 200 руд ч.4+ч.5")
	check(ItemCatalogCore.get_ids_by_category("upgrade").size() == 12, "catalog: 12 улучшений")
	check(ItemCatalogCore.get_ids_by_category("potion").size() == 10, "catalog: 10 зелий")
	check(ItemCatalogCore.get_ids_by_category("oil").size() == 10, "catalog: 10 масел")
	check(ItemCatalogCore.get_ids_by_category("magic").size() == 8, "catalog: 8 свитков")
	check(ItemCatalogCore.get_ids_by_category("gift").size() == 8, "catalog: 8 подарков")
	check(ItemCatalogCore.get_total_registered() == 30 + 30 + 41 + 61 + 200 + 12 + 36,
		"catalog: всего зарегистрировано 410 предметов")

	# 2) Валидатор каталога.
	var vcheck: Dictionary = ItemCatalogValidator.run_all_checks(Inventory)
	check(bool(vcheck["ok"]), "catalog: ItemCatalogValidator ok (%d проверено)" % int(vcheck["checked"]))
	if not bool(vcheck["ok"]):
		print("validator errors: ", vcheck["errors"])

	# 3) Все предметы паков есть в Inventory с ценой > 0.
	var missing: Array[String] = []
	for cat in ItemCatalogCore.get_all_categories():
		for id_var in ItemCatalogCore.get_ids_by_category(cat):
			var iid := String(id_var)
			var info: Dictionary = Inventory.get_item_info(iid)
			if info.is_empty() or int(info.get("price", 0)) <= 0:
				missing.append(iid)
	check(missing.is_empty(), "catalog: все предметы в Inventory с ценой (пропало: %s)" % str(missing))

	# 4) Рецепты: все id ингредиентов и результатов существуют.
	var bad_recipes: Array[String] = []
	for pack_recipes in [CatalogCraftUpgradesPack.RECIPES, CatalogPotionsMagicPack.RECIPES]:
		for rid_var in Dictionary(pack_recipes).keys():
			var rid := String(rid_var)
			var rec: Dictionary = pack_recipes[rid]
			var res_id := String(rec["result"])
			if Inventory.get_item_info(res_id).is_empty():
				bad_recipes.append(rid + ": нет результата " + res_id)
			for ing_var in Dictionary(rec["ingredients"]).keys():
				if Inventory.get_item_info(String(ing_var)).is_empty():
					bad_recipes.append(rid + ": нет ингредиента " + String(ing_var))
	check(bad_recipes.is_empty(), "catalog: все id рецептов существуют (%s)" % str(bad_recipes))

	# 5) Нет эксплойта в рецептах: sell(result)*count < сумма цен ингредиентов.
	var exploits: Array[String] = []
	for pack_recipes in [CatalogCraftUpgradesPack.RECIPES, CatalogPotionsMagicPack.RECIPES]:
		for rid_var in Dictionary(pack_recipes).keys():
			var rid := String(rid_var)
			var rec: Dictionary = pack_recipes[rid]
			var res_price := int(Inventory.get_item_info(String(rec["result"])).get("price", 0))
			var sell := BalanceSystem.sell_price(res_price) * int(rec.get("count", 1))
			var cost := 0
			for ing_var in Dictionary(rec["ingredients"]).keys():
				cost += int(Inventory.get_item_info(String(ing_var)).get("price", 0)) * int(rec["ingredients"][ing_var])
			if sell >= cost:
				exploits.append("%s: sell %d >= cost %d" % [rid, sell, cost])
	check(exploits.is_empty(), "catalog: в 59 рецептах нет эксплойта (%s)" % str(exploits))

	# 6) Дроп с монстров и витрины мастеров — все id существуют.
	var bad_drops: Array[String] = []
	for entries in CatalogWorldSources.MONSTER_EXTRA_DROPS.values():
		for e in entries:
			if Inventory.get_item_info(String(Dictionary(e)["id"])).is_empty():
				bad_drops.append(String(Dictionary(e)["id"]))
	check(bad_drops.is_empty(), "catalog: все id дропа с монстров существуют (%s)" % str(bad_drops))
	var bad_shop: Array[String] = []
	for entries in CatalogTradeIntegration.MASTER_SHOPS.values():
		for e in entries:
			if Inventory.get_item_info(String(Dictionary(e)["id"])).is_empty():
				bad_shop.append(String(Dictionary(e)["id"]))
	check(bad_shop.is_empty(), "catalog: все id витрин мастеров существуют (%s)" % str(bad_shop))

	# 7) Глубокие инструменты — в витрине Олега с ранга S.
	var deep_in_shop := false
	for e in CatalogTradeIntegration.MASTER_SHOPS["oleg"]:
		if String(Dictionary(e)["id"]) == "pick_deep_lantern_pro" and int(Dictionary(e)["rank"]) == 6:
			deep_in_shop = true
	check(deep_in_shop, "catalog: pick_deep_lantern_pro у Олега с ранга S")
	var deep_axe := false
	for e in CatalogTradeIntegration.MASTER_SHOPS["oleg"]:
		if String(Dictionary(e)["id"]) == "axe_deep_root_cleaver" and int(Dictionary(e)["rank"]) == 6:
			deep_axe = true
	check(deep_axe, "catalog: axe_deep_root_cleaver у Олега с ранга S")

	# 8) Рука: новые кирка/топор дают режим pickaxe/axe, оружие — weapon.
	Inventory.add_item("pick_copper", 1)
	Inventory.equip("pick_copper")
	check(String(m.get_hand_mode()) == "pickaxe", "catalog: pick_copper -> режим pickaxe")
	Inventory.unequip("tool")
	Inventory.add_item("axe_copper_broad", 1)
	Inventory.equip("axe_copper_broad")
	check(String(m.get_hand_mode()) == "axe", "catalog: axe_copper_broad -> режим axe")
	Inventory.unequip("tool")
	Inventory.add_item("wpn_oak_club", 1)
	Inventory.equip("wpn_oak_club")
	check(String(m.get_hand_mode()) == "weapon", "catalog: wpn_oak_club -> режим weapon")
	Inventory.unequip("weapon")

	# 9) GatheringRules: новая кирка подходит к ore_rock, новый топор — к wood_node.
	Inventory.add_item("pick_copper", 1)
	var r1: Dictionary = GatheringRules.check("ore_rock", Inventory)
	check(bool(r1["ok"]) and String(r1["tool_id"]) == "pick_copper", "catalog: GatheringRules берёт pick_copper для ore_rock")
	Inventory.add_item("axe_copper_broad", 1)
	var r2: Dictionary = GatheringRules.check("wood_node", Inventory)
	check(bool(r2["ok"]) and String(r2["tool_id"]) == "axe_copper_broad", "catalog: GatheringRules берёт axe_copper_broad для wood_node")
	check(GatheringRules.gather_time("ore_rock", "pick_copper") > 0.0, "catalog: gather_time новой кирки > 0")
	check(GatheringRules.swing_anim("pick_copper") == "swing_pickaxe", "catalog: swing_anim новой кирки")

	# 10) Жилы мира: спавн в 5 зонах, клетки внутри границ и не в стенах.
	var vein_zones := {"north_forest_2": 3, "ash_wastes": 4, "mine": 5, "mine_depths": 4, "mine_depth_3": 4}
	for zone_id in vein_zones.keys():
		m.load_zone(zone_id, Vector2i(48, 36))
		await _wait(3)
		var nodes: Array = m.world_sources._nodes
		check(nodes.size() == int(vein_zones[zone_id]),
			"catalog: жилы %s — %d/%d" % [zone_id, nodes.size(), int(vein_zones[zone_id])])
		var bad_cells: Array[String] = []
		for n in nodes:
			var cell: Vector2i = m.ground.local_to_map((n as Node2D).global_position)
			if not m.current_bounds.has_point(cell):
				bad_cells.append("вне границ %s" % str(cell))
			elif m._grid_walls.has(cell):
				bad_cells.append("в стене %s" % str(cell))
		check(bad_cells.is_empty(), "catalog: жилы %s на живых клетках (%s)" % [zone_id, str(bad_cells)])
