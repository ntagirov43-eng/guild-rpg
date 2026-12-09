extends Node
## Перепланировка деревни Осколье (2026-12-07): новые дороги, дома, двери,
## посты и маршруты жителей по Gemini-паку village_layout_overhaul.
## Запуск: godot --headless --path . res://tests/village_probe.tscn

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


func _player_cell(main: Node) -> Vector2i:
	return (main.get("ground") as TileMapLayer).local_to_map((main.get("player") as Node2D).global_position)


func _run() -> void:
	TimeSystem.frozen = true
	var main = _spawn_main()
	await _wait(5)
	var MainScript: GDScript = load("res://scripts/main.gd")

	# ---------- 1. живые таблицы: двери, посты, маршруты ----------
	var objs: Array = MapLayout.get_zone_objects("village")
	var by_type := {}
	for o in objs:
		by_type[String(o["type"])] = Vector2i(int(o["x"]), int(o["y"]))
	check(by_type.get("door_guild", Vector2i(-1, -1)) == Vector2i(28, 23), "village doors: guild (28,23)")
	check(by_type.get("door_boris_house", Vector2i(-1, -1)) == Vector2i(38, 19), "village doors: boris (38,19)")
	check(by_type.get("door_oleg_house", Vector2i(-1, -1)) == Vector2i(56, 18), "village doors: oleg (56,18)")
	check(by_type.get("door_marta_house", Vector2i(-1, -1)) == Vector2i(70, 26), "village doors: marta (70,26)")
	check(by_type.get("door_tom_house", Vector2i(-1, -1)) == Vector2i(78, 43), "village doors: tom (78,43)")
	check(by_type.get("door_hero_house", Vector2i(-1, -1)) == Vector2i(26, 48), "village doors: hero (26,48)")
	check(by_type.get("door_elder_house", Vector2i(-1, -1)) == Vector2i(40, 48), "village doors: elder (40,48)")
	check(by_type.get("door_anna_house", Vector2i(-1, -1)) == Vector2i(58, 48), "village doors: anna (58,48)")
	check(by_type.get("portal_west_meadow", Vector2i(-1, -1)) == Vector2i(0, 36), "village portals: portal_west_meadow (0,36) — выход к Западным лугам")
	check(by_type.get("portal_mine", Vector2i(-1, -1)) == Vector2i(47, 0), "village portals: portal_mine остался (47,0)")
	check(by_type.get("portal_forest", Vector2i(-1, -1)) == Vector2i(95, 36), "village portals: portal_forest остался (95,36)")
	check(by_type.get("spawn_hero", Vector2i(-1, -1)) == Vector2i(26, 50), "village spawn: spawn_hero (26,50)")
	check(by_type.get("fountain", Vector2i(-1, -1)) == Vector2i(48, 36), "village plaza: фонтан (48,36)")
	check(by_type.get("stall", Vector2i(-1, -1)) == Vector2i(43, 31) or by_type.get("stall", Vector2i(-1, -1)) == Vector2i(52, 31), "village plaza: прилавок на площади")
	var stalls := 0
	for o in objs:
		if String(o["type"]) == "stall":
			stalls += 1
			check(40 <= int(o["x"]) and int(o["x"]) <= 56 and 30 <= int(o["y"]) and int(o["y"]) <= 42, "village plaza: stall (%d,%d) внутри площади" % [int(o["x"]), int(o["y"])])
	check(stalls == 2, "village plaza: ровно 2 прилавка")

	# ---------- 2. следы домов не пересекаются (из живых таблиц) ----------
	var foot := {"guild_house": Vector2i(8, 6), "hero_house": Vector2i(5, 5),
		"villager_house": Vector2i(5, 5), "villager_house_2": Vector2i(5, 5),
		"villager_house_3": Vector2i(5, 5), "villager_house_4": Vector2i(5, 5),
		"villager_house_5": Vector2i(5, 5)}
	var rects: Array = []
	for o in objs:
		var t := String(o["type"])
		if foot.has(t):
			rects.append([t, Rect2i(int(o["x"]), int(o["y"]), (foot[t] as Vector2i).x, (foot[t] as Vector2i).y)])
	check(rects.size() == 10, "village houses: 10 домов в таблице")
	var overlap := false
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			if (rects[i][1] as Rect2i).intersects(rects[j][1] as Rect2i):
				overlap = true
	check(not overlap, "village houses: следы домов не пересекаются")

	# ---------- 3. живая сетка после построения деревни ----------
	main.load_zone("village", Vector2i(26, 50))
	await _wait(3)
	var walls: Dictionary = main.get("_grid_walls")
	check(main.current_zone == "village", "village grid: зона построена")
	check(not walls.has(Vector2i(26, 50)), "village grid: спавн (26,50) проходим")
	check(_player_cell(main) == Vector2i(26, 50), "village spawn: герой стоит на (26,50)")
	# следы домов — в живой сетке
	for r in rects:
		var rc: Rect2i = r[1]
		var all_walls := true
		for x in range(rc.position.x, rc.end.x):
			for y in range(rc.position.y, rc.end.y):
				if not walls.has(Vector2i(x, y)):
					all_walls = false
		check(all_walls, "village grid: след %s (%d,%d) %dx%d в сетке" % [String(r[0]), rc.position.x, rc.position.y, rc.size.x, rc.size.y])
	# двери — низ-центр следа (клетка двери в сетке, как живьём)
	check(walls.has(Vector2i(28, 23)), "village grid: дверь гильдии (28,23) — низ следа")
	check(walls.has(Vector2i(70, 26)), "village grid: дверь Марты (70,26) — низ следа")

	# ---------- 4. выходы, посты, маршруты — вне живой сетки ----------
	var exits := {"anna": Vector2i(58, 50), "boris": Vector2i(38, 21), "elder": Vector2i(40, 50),
		"guild": Vector2i(28, 25), "hero": Vector2i(26, 50), "marta": Vector2i(70, 28),
		"oleg": Vector2i(56, 20), "tom": Vector2i(78, 45)}
	for key in exits:
		check(not walls.has(exits[key]), "village exits: выход %s %s проходим" % [key, str(exits[key])])
	# PORTAL_LINKS совпадают с выходами
	check(MainScript.PORTAL_LINKS["anna_house:door_exit"][1] == Vector2i(58, 50), "village links: anna exit (58,50)")
	check(MainScript.PORTAL_LINKS["boris_house:door_exit"][1] == Vector2i(38, 21), "village links: boris exit (38,21)")
	check(MainScript.PORTAL_LINKS["elder_house:door_exit"][1] == Vector2i(40, 50), "village links: elder exit (40,50)")
	check(MainScript.PORTAL_LINKS["guild_interior:door_exit"][1] == Vector2i(28, 25), "village links: guild exit (28,25)")
	check(MainScript.PORTAL_LINKS["house_interior:door_exit"][1] == Vector2i(26, 50), "village links: hero exit (26,50)")
	check(MainScript.PORTAL_LINKS["marta_house:door_exit"][1] == Vector2i(70, 28), "village links: marta exit (70,28)")
	check(MainScript.PORTAL_LINKS["oleg_house:door_exit"][1] == Vector2i(56, 20), "village links: oleg exit (56,20)")
	check(MainScript.PORTAL_LINKS["tom_house:door_exit"][1] == Vector2i(78, 45), "village links: tom exit (78,45)")
	# RESIDENT_DOORS / RESIDENT_POST_CELLS совпадают с таблицами карты
	for npc_id in ["marta", "tom", "anna", "oleg", "boris", "elder"]:
		check((MainScript.RESIDENT_DOORS[npc_id] as Vector2i) == by_type["door_" + npc_id + "_house"], "village doors: RESIDENT_DOORS %s = объект двери" % npc_id)
		check((MainScript.RESIDENT_POST_CELLS[npc_id] as Vector2i) == by_type["npc_post_" + npc_id], "village posts: RESIDENT_POST_CELLS %s = объект поста" % npc_id)
	# маршруты: все точки проходимы по живой сетке
	var routes: Dictionary = MapLayout.get_npc_routes("village")
	check(routes.size() == 6, "village routes: 6 маршрутов жителей")
	for npc_id in routes:
		var route: Dictionary = routes[npc_id]
		check(not walls.has(route["post"]), "village routes: пост %s %s проходим" % [npc_id, str(route["post"])])
		for wp in route["waypoints"]:
			check(not walls.has(Vector2i(wp)), "village routes: точка %s %s проходима" % [npc_id, str(wp)])
	# посты торговцев совпадают с новыми
	for npc_id in ["marta", "tom", "anna", "oleg", "boris", "elder"]:
		check((Merchants.MERCHANTS[StringName(npc_id)]["post"] as Vector2i) == (MainScript.RESIDENT_POST_CELLS[npc_id] as Vector2i), "village merchants: пост %s совпадает" % npc_id)

	# ---------- 5. дороги и деревья ----------
	var road_rects: Array = MapLayout.ROAD_RECTS.get("village", [])
	check(road_rects.size() == 22, "village roads: 22 прямоугольника")
	var plaza_ok := false
	for r in road_rects:
		if String(r.get("tile", "")) == "cobble" and int(r.get("x1", 0)) == 40 and int(r.get("y1", 0)) == 30 and int(r.get("x2", 0)) == 56 and int(r.get("y2", 0)) == 42:
			plaza_ok = true
	check(plaza_ok, "village roads: площадь cobble {40,30-56,42}")
	var road_cells := {}
	for r in road_rects:
		for x in range(int(r["x1"]), int(r["x2"]) + 1):
			for y in range(int(r["y1"]), int(r["y2"]) + 1):
				road_cells[Vector2i(x, y)] = true
	var trees := 0
	var tree_on_road := false
	for o in objs:
		if String(o["type"]).begins_with("tree_"):
			trees += 1
			if road_cells.has(Vector2i(int(o["x"]), int(o["y"]))):
				tree_on_road = true
	var obj_trees := 0
	for o in MapLayout.OBJECTS["village"]:
		if String(o["type"]).begins_with("tree_"):
			obj_trees += 1
	check(obj_trees == 39, "village trees: 39 ручных деревьев (как раньше)")
	# С 2026-12-08 build_organic_decor работает для всех уличных зон:
	# деревня получает 109 процедурных деревьев (цель 115), итого 148.
	check(trees == 148, "village trees: 148 деревьев (39 ручных + 109 процедурных)")
	check(not tree_on_road, "village trees: ни одно дерево не стоит на дороге")

	# ---------- 6. дверь -> интерьер -> обратно ----------
	main.load_zone("marta_house", Vector2i(8, 11))
	await _wait(3)
	check(main.current_zone == "marta_house", "village doors: вход в дом Марты")
	check(_player_cell(main) == Vector2i(8, 11), "village doors: спавн в доме (8,11)")
	main.load_zone("village", MainScript.PORTAL_LINKS["marta_house:door_exit"][1])
	await _wait(3)
	check(main.current_zone == "village" and _player_cell(main) == Vector2i(70, 28), "village doors: выход из дома Марты -> (70,28)")
	main.load_zone("guild_interior", Vector2i(11, 15))
	await _wait(3)
	check(main.current_zone == "guild_interior", "village doors: вход в гильдию")
	main.load_zone("village", MainScript.PORTAL_LINKS["guild_interior:door_exit"][1])
	await _wait(3)
	check(main.current_zone == "village" and _player_cell(main) == Vector2i(28, 25), "village doors: выход из гильдии -> (28,25)")

	# ---------- 7. защита сейвов: клетка-стена сдвигается к свободной ----------
	main.load_zone("village", Vector2i(58, 14)) # старая дверь Олега — теперь внутри его дома
	await _wait(3)
	var snapped := _player_cell(main)
	check(snapped != Vector2i(58, 14) and not walls.has(snapped), "village save: спавн (58,14) сдвинут к свободной %s" % str(snapped))
	main.load_zone("village", Vector2i(70, 24)) # внутри нового дома Марты
	await _wait(3)
	snapped = _player_cell(main)
	check(snapped != Vector2i(70, 24) and not (main.get("_grid_walls") as Dictionary).has(snapped), "village save: спавн (70,24) сдвинут к свободной %s" % str(snapped))
	check(Steering.snap_free(Vector2i(26, 50), 12) == Vector2i(26, 50), "village save: snap_free свободную клетку не двигает")
