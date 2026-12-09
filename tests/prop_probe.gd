extends Node
## Проба наполнения карты (2026-12-08): 64 текстуры пропов из decor_new,
## 252 расстановки (180 план 1 + 72 план 2), проходимость ворот и разрушенных
## арок (центр проходим), спавны порталов не в стенах, декали без коллизии,
## пропы не зарегистрированы как рубимые деревья.
## Запуск: godot --headless --path . res://tests/prop_probe.tscn

var _passes := 0
var _failures: Array[String] = []

func check(cond: bool, test_name: String) -> void:
	if cond:
		_passes += 1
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

func _load_json(path: String) -> Variant:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	return JSON.parse_string(f.get_as_text())

func _objs_at(zone_id: String) -> Dictionary:
	var out := {}
	for o in MapLayout.get_zone_objects(zone_id):
		out["%s|%d|%d" % [String(o["type"]), int(o["x"]), int(o["y"])]] = true
	return out

func _wall_cells(zone_id: String, prop_id: String, x: int, y: int, prop_data: Dictionary) -> Array:
	var d: Array = prop_data[prop_id]
	var w: int = int(d[0])
	var h: int = int(d[1])
	var col_mode: int = int(d[2])
	var cells: Array = []
	for dx in w:
		for dy in h:
			if col_mode == 2 and dx != 0 and dx != w - 1:
				continue
			if col_mode == 0:
				continue
			cells.append(Vector2i(x + dx, y + dy))
	return cells

func _center_cells(prop_id: String, x: int, y: int, prop_data: Dictionary) -> Array:
	var d: Array = prop_data[prop_id]
	var w: int = int(d[0])
	var h: int = int(d[1])
	var cells: Array = []
	if int(d[2]) != 2:
		return cells
	for dy in h:
		cells.append(Vector2i(x + 1, y + dy))
	return cells

func _point_blocked(main: Node, cell: Vector2i) -> bool:
	var space: PhysicsDirectSpaceState2D = main.get_world_2d().direct_space_state
	var q := PhysicsPointQueryParameters2D.new()
	q.position = (main as Node).call("cell_center", cell)
	q.collide_with_bodies = true
	q.collide_with_areas = false
	return not space.intersect_point(q).is_empty()

func _run() -> void:
	var MainScript: GDScript = load("res://scripts/main.gd")
	var prop_tex: Dictionary = MainScript.PROP_TEX
	var prop_data: Dictionary = MainScript.PROP_DATA

	# ---------- 1. реестр: 64 пропа, текстуры и размеры ----------
	var reg: Variant = _load_json("res://assets/icons_new/decor_map.json")
	check(reg is Dictionary, "decor_map.json открывается")
	if not (reg is Dictionary):
		return
	check((reg as Dictionary).size() == 64, "пропов в реестре: 64 (факт %d)" % (reg as Dictionary).size())
	var n := 0
	for pid in (reg as Dictionary).keys():
		var e: Dictionary = (reg as Dictionary)[pid]
		var path: String = "res://" + String(e["file"])
		check(prop_tex.has(pid), "PROP_TEX has %s" % pid)
		check(ResourceLoader.exists(path), "файл есть %s" % path)
		if prop_data.has(pid):
			var d: Array = prop_data[pid]
			check(int(d[0]) == int(e["w"]) and int(d[1]) == int(e["h"]),
				"размер %s %dx%d" % [pid, int(e["w"]), int(e["h"])])
			var want_col: int = 0
			var c = e["col"]
			if c is String and c == "center":
				want_col = 2
			elif c == true:
				want_col = 1
			check(int(d[2]) == want_col, "коллизия %s mode %d" % [pid, want_col])
			var tex: Texture2D = prop_tex[pid]
			check(tex != null and tex.get_size() == Vector2(128, 128), "текстура 128x128 %s" % pid)
		n += 1
	check(n == 64, "всего проверено 64 пропа")

	# ---------- 2. расстановки по данным: 180 + 72 ----------
	var p1: Variant = _load_json("res://assets/icons_new/fill_proposed.json")
	var p2: Variant = _load_json("res://assets/icons_new/fill2_proposed.json")
	check(p1 is Array and (p1 as Array).size() == 184, "план 1: 184 записи в файле")
	check(p2 is Array and (p2 as Array).size() == 72, "план 2: 72 записи в файле")
	var removed: Array = [
		["forest_2", "plant_decor", 47, 48],
		["forest_2", "tree_leafy_whole", 42, 49],
		["hound_forest", "table", 17, 26],
		["hound_forest", "chair", 16, 26],
	]
	# Карта v3 (2026-12-09, M3.3): 5 пропов убраны с карты, 2 перенесены.
	# JSON плана хранит исходные координаты; удаления/переносы — здесь,
	# по тому же образцу, что и removed для плана 1.
	var removed2: Array = [
		["village", "prop_stone_gate", 92, 35],
		["village", "prop_stone_gate", 3, 35],
		["stoneford_village", "prop_stone_gate", 92, 35],
		["ash_wastes", "prop_ruin_arch", 40, 35],
		["ash_wastes", "prop_ruin_arch", 56, 35],
	]
	var moved2: Dictionary = {
		"village|prop_ivy_arch|58|50": Vector2i(58, 54),
		"village|prop_brick_oven|60|19": Vector2i(64, 17),
	}
	var placed := 0
	for e in (p1 as Array):
		var key: Array = [String(e[0]), String(e[1]), int(e[2]), int(e[3])]
		if removed.has(key):
			continue
		var objs: Dictionary = _objs_at(String(e[0]))
		check(objs.has("%s|%d|%d" % [String(e[1]), int(e[2]), int(e[3])]),
			"план 1 на месте: %s %s (%d,%d)" % [String(e[0]), String(e[1]), int(e[2]), int(e[3])])
		placed += 1
	check(placed == 180, "план 1 вшит: 180 (факт %d)" % placed)
	for e in (p2 as Array):
		var key2: Array = [String(e[0]), String(e[1]), int(e[2]), int(e[3])]
		var objs: Dictionary = _objs_at(String(e[0]))
		if removed2.has(key2):
			check(not objs.has("%s|%d|%d" % [String(e[1]), int(e[2]), int(e[3])]),
				"план 2 удалён: %s %s (%d,%d)" % [String(e[0]), String(e[1]), int(e[2]), int(e[3])])
			placed += 1
			continue
		var mkey2: String = "%s|%s|%d|%d" % [String(e[0]), String(e[1]), int(e[2]), int(e[3])]
		if moved2.has(mkey2):
			var mc2: Vector2i = moved2[mkey2]
			check(objs.has("%s|%d|%d" % [String(e[1]), mc2.x, mc2.y]),
				"план 2 перенесён: %s %s (%d,%d) -> (%d,%d)" % [String(e[0]), String(e[1]), int(e[2]), int(e[3]), mc2.x, mc2.y])
			check(not objs.has("%s|%d|%d" % [String(e[1]), int(e[2]), int(e[3])]),
				"план 2 старое место пусто: %s %s (%d,%d)" % [String(e[0]), String(e[1]), int(e[2]), int(e[3])])
			placed += 1
			continue
		check(objs.has("%s|%d|%d" % [String(e[1]), int(e[2]), int(e[3])]),
			"план 2 на месте: %s %s (%d,%d)" % [String(e[0]), String(e[1]), int(e[2]), int(e[3])])
		placed += 1
	check(placed == 252, "всего вшито: 252 (факт %d)" % placed)
	for e in removed:
		var objs: Dictionary = _objs_at(String(e[0]))
		check(not objs.has("%s|%d|%d" % [String(e[1]), int(e[2]), int(e[3])]),
			"удалённая запись плана 1 отсутствует: %s %s (%d,%d)" % [String(e[0]), String(e[1]), int(e[2]), int(e[3])])

	# ---------- 3. живые зоны: стены, проходы, спавны ----------
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	add_child(main)
	await _wait(5)

	# Ворота и арки: центр проходим (нет в _grid_walls, нет тела в физике),
	# боковые колонки — стены. Фонтан — все 9 клеток стены. Декаль — без стен.
	# Карта v3 (2026-12-09, M3.3): из 6 ворот/арок списка осталась только
	# северная village (46,3); остальные 5 убраны — их проверяет removed2 выше.
	var gates: Array = [
		["village", "prop_stone_gate", 46, 3],
	]
	var live_zones: Array = [
		["village", Vector2i(26, 50)],
		["forest_2", Vector2i(2, 35)],
		["hound_forest", Vector2i(2, 35)],
		["ash_wastes", Vector2i(2, 35)],
		["stoneford_village", Vector2i(2, 35)],
		["mine_depth_5", Vector2i(47, 69)],
	]
	for lz in live_zones:
		var z: String = String(lz[0])
		main.load_zone(z, lz[1])
		await _wait(3)
		check(main.current_zone == z, "зона загружена: %s" % z)
		var walls: Dictionary = main.get("_grid_walls")
		var trees: Dictionary = main.get("_trees")
		# спавн героя и спавны порталов — не в стенах
		var spawn_cells: Array = []
		if z == "village":
			spawn_cells = [Vector2i(26, 50), Vector2i(93, 36), Vector2i(2, 36), Vector2i(47, 2)]
		elif z == "stoneford_village":
			spawn_cells = [Vector2i(93, 35), Vector2i(24, 22), Vector2i(60, 20), Vector2i(30, 54)]
		for sc in spawn_cells:
			check(not walls.has(sc), "%s: спавн %s проходим" % [z, str(sc)])
		# пропы зоны: стены на месте, декали без стен, пропы не в _trees
		for e in (p2 as Array):
			if String(e[0]) != z:
				continue
			var key3: Array = [String(e[0]), String(e[1]), int(e[2]), int(e[3])]
			if removed2.has(key3):
				continue
			var pid: String = String(e[1])
			var cx: int = int(e[2])
			var cy: int = int(e[3])
			var mkey3: String = "%s|%s|%d|%d" % [String(e[0]), pid, cx, cy]
			if moved2.has(mkey3):
				var mc3: Vector2i = moved2[mkey3]
				cx = mc3.x
				cy = mc3.y
			for wc in _wall_cells(z, pid, cx, cy, prop_data):
				check(walls.has(wc), "%s: стена %s %s" % [z, pid, str(wc)])
			for cc in _center_cells(pid, cx, cy, prop_data):
				check(not walls.has(cc), "%s: центр %s %s проходим" % [z, pid, str(cc)])
				check(not _point_blocked(main, cc), "%s: физика центра %s %s свободна" % [z, pid, str(cc)])
			var d: Array = prop_data[pid]
			if int(d[2]) == 0:
				for dx in int(d[0]):
					for dy in int(d[1]):
						check(not walls.has(Vector2i(cx + dx, cy + dy)),
							"%s: декаль %s (%d,%d) без стен" % [z, pid, cx + dx, cy + dy])
			for dx in int(d[0]):
				for dy in int(d[1]):
					check(not trees.has(Vector2i(cx + dx, cy + dy)),
						"%s: проп %s (%d,%d) не дерево" % [z, pid, cx + dx, cy + dy])
	# ворота по списку — центр проходим и в физике (зоны уже загружены выше:
	# village, stoneford, ash_wastes — проверяем стены/центры по последней
	# загруженной зоне каждого типа через повторную загрузку)
	for g in gates:
		var z: String = String(g[0])
		var gspawn := Vector2i(26, 50)
		if z != "village":
			gspawn = Vector2i(2, 35)
		main.load_zone(z, gspawn)
		await _wait(3)
		var walls: Dictionary = main.get("_grid_walls")
		for wc in _wall_cells(z, String(g[1]), int(g[2]), int(g[3]), prop_data):
			check(walls.has(wc), "ворота %s (%d,%d): стена %s" % [z, int(g[2]), int(g[3]), str(wc)])
		for cc in _center_cells(String(g[1]), int(g[2]), int(g[3]), prop_data):
			check(not walls.has(cc), "ворота %s (%d,%d): центр %s проходим" % [z, int(g[2]), int(g[3]), str(cc)])
			check(not _point_blocked(main, cc), "ворота %s (%d,%d): физика центра %s свободна" % [z, int(g[2]), int(g[3]), str(cc)])

	# ---------- 4. процедурный декор: деревья и декали по всем 20 зонам ----------
	var outdoor: Array[String] = ["village", "forest", "forest_2", "forest_3",
		"hound_forest", "ash_approach", "ash_wastes", "gloam_approach", "gloam_grove",
		"abyss_approach", "abyss_rift", "north_forest_1", "north_forest_2",
		"west_meadow", "west_thicket", "west_canyon", "stoneford_village",
		"east_ashlands", "east_spire", "east_sanctum"]
	for z in outdoor:
		var a: Array = MapLayout.get_zone_objects(z)
		var b: Array = MapLayout.get_zone_objects(z)
		var trees_n := 0
		var decals_n := 0
		var sig_a := ""
		var sig_b := ""
		for o in a:
			var t: String = String(o["type"])
			if t.begins_with("tree_") or t == "rock" or t == "ruin_pillar":
				trees_n += 1
				sig_a += "%s%d,%d;" % [t, int(o["x"]), int(o["y"])]
			if t.begins_with("decal_") or t == "prop_flower_bush" or t == "prop_mushrooms_red" or t == "prop_glow_mushrooms" or t == "prop_gloam_fern":
				decals_n += 1
		for o in b:
			var t: String = String(o["type"])
			if t.begins_with("tree_") or t == "rock" or t == "ruin_pillar":
				sig_b += "%s%d,%d;" % [t, int(o["x"]), int(o["y"])]
		check(sig_a == sig_b and sig_a != "", "декор %s детерминирован" % z)
		check(trees_n >= 40, "декор %s: деревьев/скал >= 40 (факт %d)" % [z, trees_n])
		# Карта v3 (2026-12-09, M3.4): у village целевой счётчик декалей 70,
		# у остальных зон — 100 и больше.
		var decal_min := 100
		if z == "village":
			decal_min = 70
		check(decals_n >= decal_min, "декали %s: >= %d (факт %d)" % [z, decal_min, decals_n])
