extends Node
## Аудит экономики: математика рангов, эксплойт доски+Марты, платное
## обновление доски, цены/лимиты, сейв экономики. Живой проект, main.tscn.
## Запуск: godot --headless --path . res://tests/econ_audit_probe.tscn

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


func _buy(main: Node, merchant: StringName, item: StringName, count: int) -> void:
	for i in count:
		Events.trade_buy_requested.emit(merchant, item)
		await _wait(2)


func _set_rank(main: Node, points: int) -> void:
	main.guild_system.guild_points = points
	main.guild_system._check_rank_up()
	main._sync_guild_mirror()
	await _wait(2)


func _run() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	add_child(main)
	await _wait(5)

	# ---------- A. Математика рангов из живых данных ----------
	var board_gp := 0
	var board_gold := 0
	for qid in main.guild_system.quests_db.keys():
		var r: Dictionary = main.guild_system.quests_db[qid]["reward"]
		board_gp += int(r["guild_points"])
		board_gold += int(r["gold"])
	print("ECON board one-time: gp=%d gold=%d" % [board_gp, board_gold])
	var story_gp := 0
	var story_gp_pre_s := 0
	var story_gold := 0
	for i in range(1, 11):
		var q: Dictionary = StoryQuests.get_quest("story_%02d" % i)
		var rw: Dictionary = q["reward"]
		story_gp += int(rw["guild_points"])
		story_gold += int(rw["gold"])
		if String(q["rank"]) != "S":
			story_gp_pre_s += int(rw["guild_points"])
	print("ECON story one-time: gp=%d gold=%d ; pre-S gp=%d" % [story_gp, story_gold, story_gp_pre_s])
	var donations_max_pre_s := 2 * 50 * 6 # ранги F..A, по 2 взноса
	var honest_pre_s: int = board_gp + story_gp_pre_s + donations_max_pre_s
	print("ECON honest max before S: %d (need 4500, slack %d)" % [honest_pre_s, honest_pre_s - 4500])
	check(honest_pre_s >= 4500, "rank S reachable by honest play (board+story pre-S+donations)")
	check(main.guild_system._calculate_rank(4810) == 6, "rank: 4810 gp = S")
	check(main.guild_system._calculate_rank(4499) == 5, "rank: 4499 gp = A (not S)")

	# ---------- B. Эксплойт: купил у Марты -> сдал на доске ----------
	main.gold = 10000
	await _set_rank(main, 0)
	var g0: int = main.gold
	var gp0: int = main.guild_system.guild_points
	var ok_cycle := true
	var d_gold1 := 0
	var d_gp1 := 0
	for cycle in 3:
		await _buy(main, &"marta", &"wood", 8)
		var took: bool = main.accept_quest("f_supplies")
		var turned: bool = main.turn_in_quest("f_supplies") if took else false
		if not (took and turned):
			ok_cycle = false
		if cycle == 0:
			d_gold1 = main.gold - g0
			d_gp1 = main.guild_system.guild_points - gp0
		print("ECON f_supplies cycle %d: took=%s turned=%s gold=%d gp=%d" % [cycle, took, turned, main.gold, main.guild_system.guild_points])
	# повтор того же задания запрещён (фикс эксплойта): 2-й и 3-й циклы не берутся
	check(not ok_cycle, "board quests are one-time: re-take blocked after turn-in")
	print("ECON f_supplies first cycle: gold %+d gp %+d" % [d_gold1, d_gp1])
	check(d_gold1 == 14 and d_gp1 == 50, "f_supplies first cycle +14g/+50gp")

	# c_leather на ранге C: кожа у Марты 6 x 10 = 60 -> награда 200 з., 400 gp
	await _set_rank(main, 700)
	print("ECON rank now: %s (index %d)" % [main.guild_rank_name, main.guild_rank_index])
	g0 = main.gold
	gp0 = main.guild_system.guild_points
	await _buy(main, &"marta", &"leather", 6)
	var took_c: bool = main.accept_quest("c_leather")
	var turned_c: bool = main.turn_in_quest("c_leather") if took_c else false
	print("ECON c_leather: took=%s turned=%s gold delta=%+d gp delta=%+d" % [took_c, turned_c, main.gold - g0, main.guild_system.guild_points - gp0])
	check(took_c and turned_c, "c_leather buy-and-deliver works")
	check(main.gold - g0 >= 140 and main.guild_system.guild_points - gp0 == 400, "c_leather net +140g/+400gp per cycle")
	# повтор сразу после сдачи запрещён
	var took_again: bool = main.accept_quest("c_leather")
	print("ECON c_leather re-take right after turn-in: %s" % took_again)
	check(not took_again, "board quest re-take blocked after completion (exploit closed)")

	# ---------- C. Платное обновление доски ----------
	var had_completed: bool = main.completed_quest_ids.has("f_supplies")
	main.gold = 10000
	var gold_before: int = main.gold
	var refreshed: bool = main.refresh_board_paid()
	print("ECON refresh: had_completed=%s refreshed=%s gold %d->%d completed now has f_supplies=%s" % [had_completed, refreshed, gold_before, main.gold, main.completed_quest_ids.has("f_supplies")])
	check(refreshed and main.completed_quest_ids.is_empty(), "refresh clears completed list (label only)")
	var took_after_refresh: bool = main.accept_quest("f_supplies")
	check(took_after_refresh, "quest takeable again only after paid refresh")
	# повтор через обновление — теперь убыточен: кожа 60 + обновление 200 (ранг C) > награда 200
	var g1: int = main.gold
	var gp1: int = main.guild_system.guild_points
	await _buy(main, &"marta", &"leather", 6)
	var took_r: bool = main.accept_quest("c_leather")
	var turned_r: bool = main.turn_in_quest("c_leather") if took_r else false
	print("ECON c_leather repeat via refresh: took=%s turned=%s gold delta=%+d gp delta=%+d (from pre-refresh %d)" % [took_r, turned_r, main.gold - g1, main.guild_system.guild_points - gp1, main.gold - gold_before])
	check(took_r and turned_r and main.gold - gold_before < 0, "refresh repeat is a gold sink (net gold negative incl. refresh cost)")

	# ---------- D. Цены и лимиты ----------
	check(Merchants.get_sell_price(&"wood") == 1, "sell wood = 1 (50% of 2)")
	check(Merchants.get_sell_price(&"crystal") == 12, "sell crystal = 12 (50% of 25)")
	check(Merchants.get_sell_price(&"gold_ore") == 20, "sell gold_ore = 20 (50% of 40)")
	check(Merchants.get_remaining_stock(&"marta", &"crystal") == 3, "Marta crystal stock 3/day")
	check(Merchants.get_remaining_stock(&"marta", &"gold_ore") == 2, "Marta gold_ore stock 2/day")
	await _buy(main, &"marta", &"crystal", 3)
	check(Merchants.get_remaining_stock(&"marta", &"crystal") == 0, "crystal stock exhausted after 3 buys")
	var gold_before_c4: int = main.gold
	Events.trade_buy_requested.emit(&"marta", &"crystal")
	await _wait(2)
	check(main.gold == gold_before_c4, "4th crystal buy rejected (stock limit)")
	check(Merchants.get_remaining_buyback(&"tom") == 15, "Tom buyback limit 15/day")
	check(Merchants.get_remaining_buyback(&"edward") == 6, "Edward buyback limit 6/day")
	check(Merchants.get_remaining_buyback(&"marta") == 40, "Marta buyback limit 40/day")

	# ---------- E. Сейв экономики ----------
	# потратим часть лимитов, сделаем взнос, сохраним и перезагрузим
	main.gold = 10000
	await _set_rank(main, 0)
	var rk: String = str(main.guild_rank_index) # ранг не понижается при сбросе очков
	var donated: bool = main.donate_to_fund()
	print("ECON donate: %s rank=%s count=%s" % [donated, rk, main.donations_by_rank.get(rk, "?")])
	check(int(main.donations_by_rank.get(rk, 0)) == 1, "donation counted in-process")
	var donated2: bool = main.donate_to_fund()
	check(int(main.donations_by_rank.get(rk, 0)) == 2, "second donation counted")
	var donated3: bool = main.donate_to_fund()
	check(not donated3 and int(main.donations_by_rank.get(rk, 0)) == 2, "third donation rejected (2/rank limit)")
	var bb_before: int = Merchants.get_remaining_buyback(&"tom")
	# продажа Тому дерева через шину
	Inventory.add_item(&"wood", 5)
	Events.trade_sell_requested.emit(&"tom", &"wood")
	await _wait(2)
	var bb_after: int = Merchants.get_remaining_buyback(&"tom")
	print("ECON buyback tom before=%d after sell=%d" % [bb_before, bb_after])
	Events.save_requested.emit()
	await _wait(5)
	# проверка 1: содержимое файла сейва
	var save_text: String = FileAccess.get_file_as_string("user://guild_rpg_save.json")
	var save_parsed = JSON.parse_string(save_text)
	var eco: Dictionary = save_parsed.get("economy", {})
	var merch: Dictionary = save_parsed.get("merchants", {})
	print("ECON save file: donations=%s stock=%s buyback=%s" % [eco.get("donations", "?"), merch.get("daily_stock_bought", "?"), merch.get("daily_buyback_used", "?")])
	check(int(Dictionary(eco.get("donations", {})).get(rk, 0)) == 2, "donations in save file")
	check(int(Dictionary(Dictionary(merch.get("daily_stock_bought", {})).get("marta", {})).get("crystal", -1)) == 3, "stock usage in save file")
	# проверка 2: явная загрузка в новый main
	var packed2: PackedScene = load("res://scenes/main.tscn")
	var main2 = packed2.instantiate()
	add_child(main2)
	await _wait(5)
	var loaded: bool = main2.load_game()
	await _wait(3)
	print("ECON after load_game: ok=%s donations rank=%s crystal stock=%d buyback tom=%d" % [loaded, main2.donations_by_rank.get(rk, "?"), Merchants.get_remaining_stock(&"marta", &"crystal"), Merchants.get_remaining_buyback(&"tom")])
	check(loaded and int(main2.donations_by_rank.get(rk, 0)) == 2, "donations survive save/load (load_game)")
	check(Merchants.get_remaining_stock(&"marta", &"crystal") == 0, "stock usage survives save/load")
	check(Merchants.get_remaining_buyback(&"tom") == bb_after, "buyback usage survives save/load")
	main2.queue_free()
	main.queue_free()
