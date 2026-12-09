extends Node
## Этап 2.5: проверка пунктов bugfix_part1 по живому коду.
##  п.1 Mining: день при загрузке; п.2 Mining: частичные удары переживают
##  save/load (dig + deposit); п.3 порталы шахт: клетки прибытия и соседи без
##  dig_stone; п.4 Spells: цена каста с mp_cost_reduce_pct + отклонённая смена
##  слота не трогает слоты и не шлёт spell_slots_changed; п.5 Skinning: бонусы
##  в ролле; п.6 Merchants: персональные лимиты Марты/Эдварда; п.7 меню:
##  прокрутка списка навыков переживает перерисовку.
## Запуск: godot --headless --path . res://tests/bugfix25_probe.tscn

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


func _run() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	add_child(main)
	await _wait(5)
	# ---------- п.1: день Mining синхронизируется при загрузке ----------
	Events.load_apply.emit({"game_day": 7, "mining": {}})
	await _wait(1)
	check(int(Mining.get("_current_day_num")) == 7, "п.1: Mining день = 7 после load_apply (got %s)" % str(Mining.get("_current_day_num")))
	Events.load_apply.emit({"game_day": 1, "mining": {}})
	await _wait(1)
	Inventory.add_item("pickaxe_wood")
	Inventory.add_item("skinning_knife")
	await _wait(2)
	check(int(Mining.get("_pickaxe_tier")) == 1, "setup: Mining видит деревянную кирку")

	# ---------- п.2: частичные удары dig_stone переживают save/load ----------
	Mining.load_data({})
	var dig_cell := Vector2i(20, 30)  # зона mine — слой 1, нужно 3 удара деревянной киркой
	Events.dig_stone_hit_requested.emit("mine", dig_cell)
	await _wait(1)
	check(not Mining.is_dig_broken("mine", dig_cell), "п.2: камень цел после 1 удара")
	var saved: Dictionary = Mining.save_data()
	check((saved.get("dig_progress", {}) as Dictionary).size() == 1, "п.2: dig_progress попал в save_data")
	Mining.load_data({})
	check(not Mining.is_dig_broken("mine", dig_cell), "п.2: после сброса камень цел")
	Mining.load_data(saved)
	Events.dig_stone_hit_requested.emit("mine", dig_cell)
	await _wait(1)
	check(not Mining.is_dig_broken("mine", dig_cell), "п.2: после загрузки 2-й удар ещё не ломает")
	Events.dig_stone_hit_requested.emit("mine", dig_cell)
	await _wait(1)
	check(Mining.is_dig_broken("mine", dig_cell), "п.2: 3-й удар ломает — прогресс пережил save/load")

	# ---------- п.2: частичные удары deposit переживают save/load ----------
	Mining.load_data({})
	var dep_cell := Vector2i(11, 49)  # ore_rock: 4 удара
	Events.deposit_hit_requested.emit("mine", "ore_rock", dep_cell)
	Events.deposit_hit_requested.emit("mine", "ore_rock", dep_cell)
	await _wait(1)
	var saved2: Dictionary = Mining.save_data()
	check((saved2.get("deposit_progress", {}) as Dictionary).size() == 1, "п.2: deposit_progress попал в save_data")
	var harvested := {"v": false}
	Events.deposit_harvested.connect(func(_z: String, _t: String, _c: Vector2i, _l: Dictionary) -> void: harvested["v"] = true)
	Mining.load_data(saved2)
	Events.deposit_hit_requested.emit("mine", "ore_rock", dep_cell)
	await _wait(1)
	check(not harvested["v"], "п.2: после загрузки 3-й удар узел не истощает")
	Events.deposit_hit_requested.emit("mine", "ore_rock", dep_cell)
	await _wait(1)
	check(harvested["v"], "п.2: 4-й удар истощает узел — прогресс пережил save/load")
	Mining.load_data({})

	# ---------- п.3: клетки прибытия шахтных порталов и соседи — без dig_stone ----------
	# Реальные прибытия по PORTAL_LINKS: в mine_depth_5 портал только нижний
	# (прибытие (47,69)); клетки (47,2) там нет — наверху глухая скала, это не баг.
	var arrivals_by_zone := {
		"mine": [Vector2i(47, 2), Vector2i(47, 69)],
		"mine_depths": [Vector2i(47, 2), Vector2i(47, 69)],
		"mine_depth_3": [Vector2i(47, 2), Vector2i(47, 69)],
		"mine_depth_4": [Vector2i(47, 2), Vector2i(47, 69)],
		"mine_depth_5": [Vector2i(47, 69)],
	}
	var mine_zones: Array = arrivals_by_zone.keys()
	var portals_ok := true
	var arrival_free := true
	for z in mine_zones:
		main.load_zone(z, Vector2i(47, 35))
		await _wait(2)
		var digs: Dictionary = main.get("_dig_nodes")
		var walls: Dictionary = main.get("_grid_walls")
		for a in arrivals_by_zone[z]:
			if digs.has(a) or walls.has(a):
				arrival_free = false
				print("п.3 DIAG: ", z, " arrival ", a, " dig=", digs.has(a), " wall=", walls.has(a))
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if digs.has(a + d):
					portals_ok = false
	check(arrival_free, "п.3: клетки прибытия (47,2)/(47,69) свободны во всех шахтных зонах")
	check(portals_ok, "п.3: соседи клеток прибытия без dig_stone во всех шахтных зонах")

	# ---------- п.4: цена каста с бонусом + отклонённая смена слота ----------
	Events.spell_unlock_requested.emit("spark_bolt")
	Events.spell_equip_requested.emit(0, "spark_bolt")
	await _wait(1)
	check(String(Spells.active_slots()[0]) == "spark_bolt", "п.4: заклинание в слоте")
	var slots_emissions := {"n": 0}
	Events.spell_slots_changed.connect(func(_s: Array) -> void: slots_emissions["n"] = int(slots_emissions["n"]) + 1)
	Events.spell_equip_requested.emit(1, "flame_arc")  # не открыто — должно игнорироваться
	await _wait(1)
	check(String(Spells.active_slots()[1]) == "", "п.4: неоткрытое заклинание в слот не встало")
	check(int(slots_emissions["n"]) == 0, "п.4: spell_slots_changed не испущен — индикатор слотов не сбит")
	Events.skill_bonuses_changed.emit({&"mp_cost_reduce_pct": 0.5})
	await _wait(1)
	Spells.load_data({"unlocked": ["spark_bolt"], "slots": ["spark_bolt", "", ""], "current_mp": 99})
	await _wait(1)
	var mp_full := Spells.get_current_mp()
	main.load_zone("village", Vector2i(20, 16))
	await _wait(2)
	Events.spell_cast_requested.emit("spark_bolt", Vector2.DOWN)
	await _wait(1)
	check(Spells.get_current_mp() == mp_full - 4, "п.4: каст со скидкой 50%% стоит 4 MP (%d -> %d)" % [mp_full, Spells.get_current_mp()])
	Events.skill_tree_sync_requested.emit()
	await _wait(1)

	# ---------- п.5: Skinning — бонусы в ролле добычи ----------
	Events.skill_bonuses_changed.emit({&"trophy_bonus_chance": 1.0, &"skinning_bonus_pct": 1.0})
	await _wait(1)
	Events.monster_killed.emit("gloam_stalker", "gloam_grove", Vector2(100, 100))
	await _wait(1)
	var corpses: Array = Skinning.get_corpses_for_zone("gloam_grove")
	check(corpses.size() == 1, "п.5: туша сталкера появилась")
	var skinned := {"loot": {}}
	Events.corpse_skinned.connect(func(_id: String, _m: String, loot: Dictionary) -> void: skinned["loot"] = loot)
	if corpses.size() == 1:
		Events.skin_corpse_requested.emit(String(corpses[0]["corpse_id"]))
		await _wait(1)
	check(int((skinned["loot"] as Dictionary).get("stalker_claw", 0)) >= 1,
		"п.5: trophy_bonus 100%% — коготь сталкера гарантирован (loot=%s)" % str(skinned["loot"]))
	check(int((skinned["loot"] as Dictionary).get("leather", 0)) >= 2,
		"п.5: skinning_bonus 100%% — выход кожи удвоен (loot=%s)" % str(skinned["loot"]))
	Events.skill_tree_sync_requested.emit()
	await _wait(1)

	# ---------- п.6: персональные лимиты торговцев целы ----------
	Merchants.reset_daily_limits()
	var marta_items := Merchants.get_shop_items(&"marta")
	var crystal_left := -1
	var gold_left := -1
	for e in marta_items:
		if String(e["id"]) == "crystal":
			crystal_left = int(e["stock_left"])
		if String(e["id"]) == "gold_ore":
			gold_left = int(e["stock_left"])
	check(crystal_left == 3, "п.6: Марта crystal лимит стока 3/день (got %d)" % crystal_left)
	check(gold_left == 2, "п.6: Марта gold_ore лимит стока 2/день (got %d)" % gold_left)
	check(Merchants.get_remaining_buyback(&"edward") == 6,
		"п.6: Эдвард — общий лимит выкупа 6/день (got %d); персонального лимита gold_ore в коде нет" % Merchants.get_remaining_buyback(&"edward"))

	# ---------- п.7: прокрутка списка навыков переживает перерисовку ----------
	Events.menu_toggle_requested.emit()
	await _wait(3)
	var menu = main.get("_rpg_menu")
	menu.open_menu(&"skill_tree")
	await _wait(3)
	var scroll := _find_scroll(menu.get("_content_box"))
	check(scroll != null, "п.7: список навыков — ScrollContainer найден")
	if scroll != null:
		# Дождаться, пока список получит размер (headless + пауза: раскладка не мгновенна).
		for i in 30:
			await _wait(1)
			if scroll.get_v_scroll_bar().max_value > 300.0:
				break
		scroll.scroll_vertical = 240
		await _wait(2)
		Events.skill_tree_sync_requested.emit()  # перерисовка списка по снимку древа
		await _wait(4)
		# Контейнер пересоздан перерисовкой — ищем новый и читаем его прокрутку.
		var scroll2 := _find_scroll(menu.get("_content_box"))
		check(scroll2 != null and scroll2.scroll_vertical > 0,
			"п.7: прокрутка сохранена после перерисовки (got %d)" % (scroll2.scroll_vertical if scroll2 != null else -1))
	menu.close_menu()
	await _wait(2)


func _find_scroll(root: Node) -> ScrollContainer:
	var stack: Array[Node] = [root]
	var best: ScrollContainer = null
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is ScrollContainer:
			best = n
		for c: Node in n.get_children():
			stack.append(c)
	return best
