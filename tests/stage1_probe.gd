extends Node
## Этап 1 полной встройки: BFS по 23 зонам на ЖИВОМ проекте (стены берутся из
## main._grid_walls после настоящей load_zone), проба торговли через шину
## Events/Merchants и загрузка контрольного сейва v6 (золото 777).
## Запуск: godot --headless --path . res://tests/stage1_probe.tscn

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


func _components(main: Node, passable_dig: bool) -> Dictionary:
	# Компоненты связности клеток без стен. dig_stone при passable_dig — проход.
	var walls: Dictionary = main.get("_grid_walls")
	var dig: Dictionary = main.get("_dig_nodes")
	var size: Vector2i = main.get("current_bounds").size
	var comp := {}
	var comp_id := 0
	for y in size.y:
		for x in size.x:
			var c := Vector2i(x, y)
			if comp.has(c) or _is_wall(walls, dig, c, passable_dig):
				continue
			comp_id += 1
			var queue: Array[Vector2i] = [c]
			comp[c] = comp_id
			while not queue.is_empty():
				var cur: Vector2i = queue.pop_back()
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var n: Vector2i = cur + d
					if n.x < 0 or n.y < 0 or n.x >= size.x or n.y >= size.y:
						continue
					if comp.has(n) or _is_wall(walls, dig, n, passable_dig):
						continue
					comp[n] = comp_id
					queue.append(n)
	return {"comp": comp, "count": comp_id}


func _is_wall(walls: Dictionary, dig: Dictionary, c: Vector2i, passable_dig: bool) -> bool:
	if passable_dig and dig.has(c):
		return false
	return bool(walls.get(c, false))


func _run() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	add_child(main)
	await _wait(5)

	# ---------- Старый сейв v6 (до проб торговли, которые пишут сейвы) ----------
	var old_text := FileAccess.get_file_as_string("user://guild_rpg_save.json")
	if old_text != "":
		var old_parsed = JSON.parse_string(old_text)
		check(old_parsed is Dictionary and int(old_parsed.get("version", 0)) == 6,
			"save: pre-existing save on disk is v6")
		check(main.load_game(), "save: pre-existing v6 save loads on the integrated build")
		await _wait(3)
	else:
		check(false, "save: a pre-existing v6 save exists on disk")

	# Сброс состояния копания: загруженный выше сейв мог нести разбитые
	# клетки из других прогонов — BFS и счётчик dig_stone меряем с чистого.
	Mining.load_data({})

	# ---------- BFS по всем 23 зонам ----------
	var zones: Array[String] = ["village", "forest", "forest_2", "forest_3",
		"hound_forest", "north_forest_1", "north_forest_2", "ash_wastes",
		"gloam_grove", "abyss_rift", "mine", "mine_depths", "mine_depth_3",
		"mine_depth_4", "mine_depth_5", "guild_interior", "house_interior",
		"marta_house", "tom_house", "anna_house", "oleg_house", "boris_house",
		"elder_house"]
	check(zones.size() == 23, "bfs: probe covers 23 zones")
	var mine_zones: Array[String] = ["mine", "mine_depths", "mine_depth_3", "mine_depth_4", "mine_depth_5"]
	for z in zones:
		var zone_id := String(z)
		main.load_zone(zone_id, Vector2i(2, 2))
		await _wait(2)
		var strict := _components(main, false)
		var open := _components(main, true)
		check(int(open["count"]) == 1, "bfs: %s fully connected when dig_stone passable (components=%d)" % [zone_id, int(open["count"])])
		if mine_zones.has(zone_id):
			check(int(strict["count"]) >= 1, "bfs: %s builds (components strict=%d)" % [zone_id, int(strict["count"])])
		else:
			check(int(strict["count"]) == 1, "bfs: %s fully connected as built (components=%d)" % [zone_id, int(strict["count"])])
		# Все порталы/двери зоны достижимы (в шахте — с учётом копания).
		# Интерьеры пропускаем: их объекты лежат под ключами раскладки.
		if zone_id.ends_with("_house") or zone_id == "guild_interior" or zone_id == "house_interior" or zone_id == "elder_house":
			continue
		var comp: Dictionary = open["comp"] if mine_zones.has(zone_id) else strict["comp"]
		var bad := 0
		for rec in MapLayout.get_zone_objects(zone_id):
			var t := String(rec.get("type", ""))
			if t.begins_with("portal_") or t.begins_with("door"):
				var cell := Vector2i(int(rec["x"]), int(rec["y"]))
				# Клетка портала может быть «стеной» объекта — проверяем соседей.
				var ok := comp.has(cell)
				if not ok:
					for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(0, 0)]:
						if comp.has(cell + d):
							ok = true
				if not ok:
					bad += 1
		check(bad == 0, "bfs: %s all portals/doors reachable (bad=%d)" % [zone_id, bad])

	# dig_stone: всего 84 клетки по шахтным зонам.
	var dig_total := 0
	for z in mine_zones:
		main.load_zone(z, Vector2i(2, 2))
		await _wait(2)
		dig_total += (main.get("_dig_nodes") as Dictionary).size()
	check(dig_total == 84, "dig: 84 dig_stone cells placed across mine zones (got %d)" % dig_total)

	# ---------- Музыка опасных зон ----------
	main.load_zone("village", Vector2i(20, 16))
	await _wait(2)
	var music = main.get("_music_player")
	check(music != null and music.stream != null and music.stream.resource_path.ends_with("music_town.ogg"), "music: town track in the village")
	check(music != null and String(music.bus) == "Music", "music: player routed to the Music bus")
	main.load_zone("hound_forest", Vector2i(4, 23))
	await _wait(2)
	check(music.stream.resource_path.ends_with("butterfly_affection.mp3"), "music: danger track in hound_forest")
	check((music.stream as AudioStreamMP3).loop, "music: danger track loops (import flag)")
	main.load_zone("ash_wastes", Vector2i(4, 23))
	await _wait(2)
	check(music.stream.resource_path.ends_with("butterfly_affection.mp3") and music.playing, "music: danger track keeps playing zone-to-zone")
	var players := 0
	for child in main.get_children():
		if child is AudioStreamPlayer and child.stream != null:
			players += 1
	check(players == 1, "music: exactly one music player after zone hops (got %d)" % players)
	main.load_zone("village", Vector2i(20, 16))
	await _wait(2)
	check(music.stream.resource_path.ends_with("music_town.ogg"), "music: back to town track in the village")

	# ---------- Торговля через Merchants/шину ----------
	main.load_zone("village", Vector2i(20, 16))
	await _wait(3)
	# Детерминированное начало: ранг F, пустая сумка, свежие дневные счётчики.
	main.guild_system.current_rank = 0
	main._sync_guild_mirror()
	Inventory.load_data({})
	Merchants.load_data({})
	main.gold = 5000
	# Олег: оружие. iron_sword ранга E при ранге F — отказ; после подъёма ранга — покупка.
	var rank0: int = main.guild_system.current_rank
	check(rank0 == 0, "trade: probe starts at guild rank F")
	var bought_ok := {"v": false}
	var rejected := {"v": false}
	Events.item_bought.connect(func(_m: String, _i: String, _p: int) -> void: bought_ok["v"] = true)
	Events.trade_rejected.connect(func(_m: String, _i: String, _r: StringName) -> void: rejected["v"] = true)
	Events.trade_buy_requested.emit("oleg", "wooden_sword")
	await _wait(2)
	check(bought_ok["v"] and Inventory.get_count("wooden_sword") >= 1, "trade: wooden_sword bought from Oleg via bus")
	var gold_after_sword: int = main.gold
	Events.trade_buy_requested.emit("oleg", "iron_sword")
	await _wait(2)
	check(rejected["v"] and Inventory.get_count("iron_sword") == 0 and main.gold == gold_after_sword,
		"trade: iron_sword rank-gated at rank F (rejected, gold intact)")
	# Марта: дневной лимит кристаллов (ранг C нужен для кристаллов в продаже).
	main.guild_system.current_rank = 3 # C
	main._sync_guild_mirror()
	rejected["v"] = false
	Events.trade_buy_requested.emit("marta", "crystal")
	Events.trade_buy_requested.emit("marta", "crystal")
	Events.trade_buy_requested.emit("marta", "crystal")
	Events.trade_buy_requested.emit("marta", "crystal")
	await _wait(2)
	check(Inventory.get_count("crystal") == 3 and rejected["v"], "trade: Marta crystal daily limit is 3 at rank C")
	# Продажа всего торговцу по его списку (Анна берёт травы/ягоды).
	Inventory.add_item("herb", 5)
	var gold_pre_sell: int = main.gold
	Events.trade_sell_all_requested.emit("anna")
	await _wait(2)
	check(Inventory.get_count("herb") == 0 and main.gold > gold_pre_sell, "trade: sell_all to Anna via bus pays gold")
	# Староста не торгует.
	var elder_info: Dictionary = Merchants.get_merchant_info("elder")
	check(not elder_info.is_empty() and not bool(elder_info.get("can_trade", true)), "trade: elder Fyodor exists and does not trade")
	check(String(elder_info.get("name", "")) == "Фёдор", "trade: elder name is Fyodor")

	# ---------- Контрольный сейв (золото 777): круг записи/чтения ----------
	main.gold = 777
	check(main.save_game(), "save: control save written with gold 777")
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("user://guild_rpg_save.json"))
	check(parsed is Dictionary and int(parsed.get("gold", -1)) == 777, "save: file on disk holds gold 777")
	main.gold = 5
	var ok_load: bool = main.load_game()
	await _wait(3)
	check(ok_load and main.gold == 777, "save: v6 control save loads, gold 777 restored (got %d)" % main.gold)
