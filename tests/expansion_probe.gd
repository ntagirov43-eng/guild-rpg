extends Node
## Расширение мира (10 зон, 2026-12-07): запад + Каменный Брод + восток.
## Проверяет реестры, порталы туда-обратно (без софтлока), спавны/узлы,
## коридор в abyss_rift, органический декор и живую загрузку всех 10 зон.
## Запуск: godot --headless --path . res://tests/expansion_probe.tscn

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


func _road_cells(layout_key: String) -> Dictionary:
	var out := {}
	for r in MapLayout.ROAD_RECTS.get(layout_key, []):
		for x in range(int(r["x1"]), int(r["x2"]) + 1):
			for y in range(int(r["y1"]), int(r["y2"]) + 1):
				out[Vector2i(x, y)] = true
	return out


func _run() -> void:
	var MainScript: GDScript = load("res://scripts/main.gd")
	var TreeChop: GDScript = load("res://scripts/tree_chopping.gd")
	var new_zones: Array[String] = ["west_meadow", "west_thicket", "west_canyon",
		"stoneford_village", "stoneford_inn_interior", "stoneford_forge_interior",
		"stoneford_herb_house", "east_ashlands", "east_spire", "east_sanctum"]
	var outdoor: Array[String] = ["west_meadow", "west_thicket", "west_canyon",
		"stoneford_village", "east_ashlands", "east_spire", "east_sanctum"]
	var interiors: Array[String] = ["stoneford_inn_interior", "stoneford_forge_interior",
		"stoneford_herb_house"]

	# ---------- 1. реестры: 26 -> 36 зон ----------
	check(MainScript.ZONE_TITLES.size() == 36, "registry: 36 зон в ZONE_TITLES (было 26)")
	check(MainScript.ZONE_SIZES.size() == 36, "registry: 36 зон в ZONE_SIZES")
	for z in new_zones:
		check(MainScript.ZONE_TITLES.has(z), "registry: %s в ZONE_TITLES" % z)
		check(MainScript.ZONE_SIZES.has(z), "registry: %s в ZONE_SIZES" % z)
		check(MainScript.LAYOUT_KEYS.has(z), "registry: %s в LAYOUT_KEYS" % z)
		check(MapLayout.ZONE_SIZES.has(z), "registry: %s в MapLayout.ZONE_SIZES" % z)
		check(MapLayout.OBJECTS.has(z), "registry: %s в MapLayout.OBJECTS" % z)
		check(String(MainScript.ZONE_SUBTITLES.get(z, "")) != "", "registry: %s есть подзаголовок" % z)
		check(MainScript.ZONE_AMBIENCE.has(z), "registry: %s в ZONE_AMBIENCE" % z)
	for z in outdoor:
		check((MainScript.ZONE_SIZES[z] as Vector2i) == Vector2i(96, 72), "registry: %s 96x72" % z)
	for z in interiors:
		check((MainScript.ZONE_SIZES[z] as Vector2i) == Vector2i(18, 14), "registry: %s 18x14" % z)
	for z in ["west_thicket", "west_canyon", "east_ashlands", "east_spire", "east_sanctum"]:
		check((MainScript.DANGER_MUSIC_ZONES as Array).has(z), "registry: %s в DANGER_MUSIC_ZONES" % z)
	check(not (MainScript.DANGER_MUSIC_ZONES as Array).has("west_meadow"), "registry: west_meadow мирная (без danger-музыки)")
	check(not (MainScript.DANGER_MUSIC_ZONES as Array).has("stoneford_village"), "registry: stoneford_village мирная (без danger-музыки)")
	check((TreeChop.PROTECTED_ZONES as Array).has(&"stoneford_village"), "registry: stoneford_village в PROTECTED_ZONES рубки")

	# ---------- 2. порталы: объект есть, спавн на дороге, обратная связь ----------
	var new_links: Array[String] = ["village:portal_west_meadow",
		"west_meadow:portal_village", "west_meadow:portal_west_thicket",
		"west_thicket:portal_west_meadow", "west_thicket:portal_west_canyon",
		"west_canyon:portal_west_thicket", "west_canyon:portal_stoneford",
		"stoneford_village:portal_west_canyon", "stoneford_village:door_stoneford_inn",
		"stoneford_inn_interior:door_exit", "stoneford_village:door_stoneford_forge",
		"stoneford_forge_interior:door_exit", "stoneford_village:door_stoneford_herb",
		"stoneford_herb_house:door_exit", "abyss_rift:portal_east_ashlands",
		"east_ashlands:portal_abyss_rift_west", "east_ashlands:portal_east_spire",
		"east_spire:portal_east_ashlands", "east_spire:portal_east_sanctum",
		"east_sanctum:portal_east_spire"]
	var pairs := {}
	for key in MainScript.PORTAL_LINKS:
		var src := String(key).split(":")[0]
		pairs[src + ">" + String((MainScript.PORTAL_LINKS[key] as Array)[0])] = true
	for key in new_links:
		var parts := String(key).split(":")
		var src: String = parts[0]
		var ptype: String = parts[1]
		check((MainScript.PORTAL_LINKS as Dictionary).has(key), "portals: ссылка %s есть" % key)
		var link: Array = MainScript.PORTAL_LINKS[key]
		var dest: String = link[0]
		var cell: Vector2i = link[1]
		check((MainScript.ZONE_SIZES as Dictionary).has(dest), "portals: %s -> зона %s существует" % [key, dest])
		var size: Vector2i = MainScript.ZONE_SIZES[dest]
		check(cell.x >= 0 and cell.y >= 0 and cell.x < size.x and cell.y < size.y,
			"portals: %s спавн %s внутри %s" % [key, str(cell), dest])
		check(pairs.has(dest + ">" + src), "portals: %s есть обратная связь %s -> %s" % [key, dest, src])
		# объект портала/двери стоит в исходной зоне
		var found := false
		for o in MapLayout.get_zone_objects(String((MainScript.LAYOUT_KEYS as Dictionary)[src])):
			if String(o["type"]) == ptype:
				found = true
		check(found, "portals: объект %s стоит в зоне %s" % [ptype, src])
		# подпись портала (кроме живых portal_village / portal_abyss_rift)
		if ptype != "portal_village":
			check((MainScript.PORTAL_LABELS as Dictionary).has(ptype), "portals: подпись %s есть" % ptype)
		# спавн в наружной зоне назначения — на дороге
		if outdoor.has(dest):
			var roads := _road_cells(String((MainScript.LAYOUT_KEYS as Dictionary)[dest]))
			check(roads.has(cell), "portals: %s спавн %s на дороге %s" % [key, str(cell), dest])

	# ---------- 3. спавны и узлы ----------
	var want_spawns := {"west_thicket": ["spawn_shadow_hound", 8],
		"west_canyon": ["spawn_ash_crawler", 9],
		"east_ashlands": ["spawn_gloam_stalker", 9],
		"east_spire": ["spawn_crystal_golem", 8],
		"east_sanctum": ["spawn_abyss_reaver", 6]}
	for z in want_spawns:
		var want: Array = want_spawns[z]
		var n := 0
		for o in MapLayout.get_zone_objects(z):
			if String(o["type"]) == String(want[0]):
				n += 1
				var c := Vector2i(int(o["x"]), int(o["y"]))
				check(c.x >= 0 and c.y >= 0 and c.x < 96 and c.y < 72,
					"spawns: %s %s внутри зоны" % [z, str(c)])
		check(n == int(want[1]), "spawns: %s %d x %s" % [z, int(want[1]), String(want[0])])
	var want_deps := {"west_meadow": 12, "west_thicket": 12, "west_canyon": 10,
		"east_ashlands": 6, "east_spire": 7, "east_sanctum": 7}
	for z in want_deps:
		var nodes: Array = GuildData.DEPOSITS.get(z, [])
		check(nodes.size() == int(want_deps[z]), "deposits: %s %d узлов" % [z, int(want_deps[z])])
		for d in nodes:
			var t := String(d["type"])
			check(GatheringRules.NODES.has(t), "deposits: %s тип узла %s известен" % [z, t])
			var c := Vector2i(int(d["x"]), int(d["y"]))
			check(c.x >= 0 and c.y >= 0 and c.x < 96 and c.y < 72,
				"deposits: %s %s %s внутри зоны" % [z, t, str(c)])

	# ---------- 4. коридор в abyss_rift ----------
	var rift_roads: Array = MapLayout.ROAD_RECTS.get("abyss_rift", [])
	var corridor_ok := false
	for r in rift_roads:
		if int(r["x1"]) == 81 and int(r["y1"]) == 34 and int(r["x2"]) == 95 and int(r["y2"]) == 36:
			corridor_ok = true
	check(corridor_ok, "corridor: прямоугольник (81,34)-(95,36) в ROAD_RECTS abyss_rift")
	var rift_cells := _road_cells("abyss_rift")
	var corridor_all := true
	for x in range(81, 96):
		for y in range(34, 37):
			if not rift_cells.has(Vector2i(x, y)):
				corridor_all = false
	check(corridor_all, "corridor: все 48 клеток (81..95, 34..36) — дорога")
	var rift_objs: Array = MapLayout.get_zone_objects("abyss_rift")
	var by_type := {}
	for o in rift_objs:
		by_type[String(o["type"])] = Vector2i(int(o["x"]), int(o["y"]))
	check(by_type.get("portal_east_ashlands", Vector2i(-1, -1)) == Vector2i(95, 35),
		"corridor: портал на восток (95,35)")
	check(by_type.get("portal_gloam_grove", Vector2i(-1, -1)) == Vector2i(0, 35),
		"corridor: старый портал на запад (0,35) на месте")

	# ---------- 5. органический декор: детерминизм, не блокирует ----------
	for z in outdoor:
		var a: Array = MapLayout.get_zone_objects(z)
		var b: Array = MapLayout.get_zone_objects(z)
		var sig_a := ""
		var sig_b := ""
		var decor := 0
		var roads := _road_cells(z)
		var bad_road := false
		var bad_bounds := false
		for o in a:
			var t := String(o["type"])
			if t.begins_with("tree_") or t == "rock" or t == "ruin_pillar":
				decor += 1
				var c := Vector2i(int(o["x"]), int(o["y"]))
				sig_a += "%d,%d;" % [c.x, c.y]
				# Руины из BASE_OBJECTS стоят на широких дорогах по дизайну
				# (прецедент: живые пилоны abyss_rift на дороге) — проверку
				# «не на дороге» применяем только к генерируемым деревьям/скалам.
				if t.begins_with("tree_") or t == "rock":
					if roads.has(c):
						bad_road = true
				if c.x < 0 or c.y < 0 or c.x >= 96 or c.y >= 72:
					bad_bounds = true
		for o in b:
			var t := String(o["type"])
			if t.begins_with("tree_") or t == "rock" or t == "ruin_pillar":
				var c := Vector2i(int(o["x"]), int(o["y"]))
				sig_b += "%d,%d;" % [c.x, c.y]
		check(sig_a == sig_b and sig_a != "", "decor: %s детерминирован (%d объектов)" % [z, decor])
		check(decor >= 40, "decor: %s не менее 40 деревьев/скал (%d)" % [z, decor])
		check(not bad_road, "decor: %s ни одно дерево не стоит на дороге" % z)
		check(not bad_bounds, "decor: %s все объекты внутри зоны" % z)
		# декор не ближе 2 клеток к спавнам порталов зоны
		var near_spawn := false
		for key in MainScript.PORTAL_LINKS:
			var link: Array = MainScript.PORTAL_LINKS[key]
			if String(link[0]) != z:
				continue
			var sc: Vector2i = link[1]
			for o in a:
				var t := String(o["type"])
				if t.begins_with("tree_") or t == "rock" or t == "ruin_pillar":
					var c := Vector2i(int(o["x"]), int(o["y"]))
					if absi(c.x - sc.x) <= 2 and absi(c.y - sc.y) <= 2:
						near_spawn = true
		check(not near_spawn, "decor: %s декор не блокирует спавны порталов" % z)

	# ---------- 6. Каменный Брод: площадь, двери, станции ----------
	var sf: Array = MapLayout.get_zone_objects("stoneford_village")
	var sf_by := {}
	for o in sf:
		sf_by[String(o["type"])] = Vector2i(int(o["x"]), int(o["y"]))
	check(sf_by.get("fountain", Vector2i(-1, -1)) == Vector2i(48, 36), "stoneford: фонтан (48,36)")
	check(sf_by.get("quest_board", Vector2i(-1, -1)) == Vector2i(42, 31), "stoneford: доска заданий (42,31)")
	check(sf_by.get("door_stoneford_inn", Vector2i(-1, -1)) == Vector2i(24, 20), "stoneford: дверь постоялого двора (24,20)")
	check(sf_by.get("door_stoneford_forge", Vector2i(-1, -1)) == Vector2i(60, 18), "stoneford: дверь мастерской (60,18)")
	check(sf_by.get("door_stoneford_herb", Vector2i(-1, -1)) == Vector2i(30, 52), "stoneford: дверь травницы (30,52)")
	check(sf_by.get("portal_west_canyon", Vector2i(-1, -1)) == Vector2i(95, 35), "stoneford: портал на восток (95,35)")
	var inn: Array = MapLayout.get_zone_objects("stoneford_inn_interior")
	var inn_by := {}
	for o in inn:
		inn_by[String(o["type"])] = Vector2i(int(o["x"]), int(o["y"]))
	check(inn_by.get("bed", Vector2i(-1, -1)) == Vector2i(2, 3), "stoneford: кровать в постоялом дворе (2,3)")
	check(inn_by.get("door_exit", Vector2i(-1, -1)) == Vector2i(8, 13), "stoneford: выход из постоялого двора (8,13)")
	var forge: Array = MapLayout.get_zone_objects("stoneford_forge_interior")
	var forge_by := {}
	for o in forge:
		forge_by[String(o["type"])] = Vector2i(int(o["x"]), int(o["y"]))
	check(forge_by.get("home_workbench", Vector2i(-1, -1)) == Vector2i(3, 3), "stoneford: верстак в мастерской (3,3)")
	check(forge_by.get("door_exit", Vector2i(-1, -1)) == Vector2i(8, 13), "stoneford: выход из мастерской (8,13)")
	var herb: Array = MapLayout.get_zone_objects("stoneford_herb_house")
	var herb_by := {}
	for o in herb:
		herb_by[String(o["type"])] = Vector2i(int(o["x"]), int(o["y"]))
	check(herb_by.get("home_alchemy", Vector2i(-1, -1)) == Vector2i(13, 4), "stoneford: алхимия у травницы (13,4)")
	check(herb_by.get("door_exit", Vector2i(-1, -1)) == Vector2i(8, 13), "stoneford: выход от травницы (8,13)")

	# ---------- 7. живая загрузка: все 10 зон + цепочки порталов ----------
	TimeSystem.frozen = true
	var main = _spawn_main()
	await _wait(5)
	# западная цепочка туда-обратно через спавны порталов
	var west_chain: Array = [
		["village", Vector2i(2, 36)], ["west_meadow", Vector2i(93, 35)],
		["west_thicket", Vector2i(93, 35)], ["west_canyon", Vector2i(93, 35)],
		["stoneford_village", Vector2i(93, 35)], ["west_canyon", Vector2i(2, 35)],
		["west_thicket", Vector2i(2, 35)], ["west_meadow", Vector2i(2, 35)],
		["village", Vector2i(2, 36)]]
	# NB: первый шаг — village уже загружена спавном; начинаем с west_meadow.
	var first := true
	for step in west_chain:
		var z: String = step[0]
		var cell: Vector2i = step[1]
		if first and z == "village":
			first = false
			continue
		first = false
		main.load_zone(z, cell)
		await _wait(3)
		check(main.current_zone == z, "live: загружена зона %s" % z)
		check(_player_cell(main) == cell, "live: спавн %s на %s" % [z, str(cell)])
	# восточная цепочка: коридор -> восток -> обратно
	main.load_zone("abyss_rift", Vector2i(93, 35))
	await _wait(3)
	check(main.current_zone == "abyss_rift", "live: загружен abyss_rift")
	check(_player_cell(main) == Vector2i(93, 35), "live: спавн в коридоре (93,35)")
	var walls: Dictionary = main.get("_grid_walls")
	var corridor_blocked := false
	for x in range(81, 96):
		for y in range(34, 37):
			if walls.has(Vector2i(x, y)):
				corridor_blocked = true
	check(not corridor_blocked, "live: коридор (81..95, 34..36) проходим в живой сетке")
	var east_chain: Array = [
		["east_ashlands", Vector2i(2, 35)], ["east_spire", Vector2i(2, 35)],
		["east_sanctum", Vector2i(2, 35)], ["east_spire", Vector2i(93, 35)],
		["east_ashlands", Vector2i(93, 35)], ["abyss_rift", Vector2i(93, 35)]]
	for step in east_chain:
		var z: String = step[0]
		var cell: Vector2i = step[1]
		main.load_zone(z, cell)
		await _wait(3)
		check(main.current_zone == z, "live: загружена зона %s" % z)
		check(_player_cell(main) == cell, "live: спавн %s на %s" % [z, str(cell)])
	# монстры в боевых зонах (считаем сразу после загрузки)
	main.load_zone("west_thicket", Vector2i(2, 35))
	await _wait(3)
	# Оборотень (2026-12-07): 8 базовых + 8 стайных + 1 оборотень = 17.
	check(get_tree().get_nodes_in_group("monsters").size() == 17, "live: west_thicket 8 + 8 стайных + 1 оборотень")
	main.load_zone("west_canyon", Vector2i(2, 35))
	await _wait(3)
	check(get_tree().get_nodes_in_group("monsters").size() == 9, "live: west_canyon 9 ползунов")
	main.load_zone("east_ashlands", Vector2i(2, 35))
	await _wait(3)
	check(get_tree().get_nodes_in_group("monsters").size() == 9, "live: east_ashlands 9 сталкеров")
	main.load_zone("east_spire", Vector2i(2, 35))
	await _wait(3)
	check(get_tree().get_nodes_in_group("monsters").size() == 8, "live: east_spire 8 големов")
	main.load_zone("east_sanctum", Vector2i(2, 35))
	await _wait(3)
	check(get_tree().get_nodes_in_group("monsters").size() == 6, "live: east_sanctum 6 жнецов")
	# интерьеры Брода: стены, станции, спавн
	main.load_zone("stoneford_inn_interior", Vector2i(8, 11))
	await _wait(3)
	check(main.current_zone == "stoneford_inn_interior", "live: загружен постоялый двор")
	check(_player_cell(main) == Vector2i(8, 11), "live: спавн в постоялом дворе (8,11)")
	check((main.get("_grid_walls") as Dictionary).has(Vector2i(2, 3)), "live: кровать (2,3) — стена сетки")
	main.load_zone("stoneford_forge_interior", Vector2i(8, 11))
	await _wait(3)
	check(main.current_zone == "stoneford_forge_interior", "live: загружена мастерская")
	check((main.get("_grid_walls") as Dictionary).has(Vector2i(3, 3)), "live: верстак (3,3) — стена сетки")
	main.load_zone("stoneford_herb_house", Vector2i(8, 11))
	await _wait(3)
	check(main.current_zone == "stoneford_herb_house", "live: загружена травница")
	check((main.get("_grid_walls") as Dictionary).has(Vector2i(13, 4)), "live: алхимия (13,4) — стена сетки")
	main.load_zone("stoneford_village", Vector2i(24, 22))
	await _wait(3)
	check(main.current_zone == "stoneford_village" and _player_cell(main) == Vector2i(24, 22),
		"live: выход из постоялого двора -> (24,22)")
