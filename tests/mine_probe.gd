extends Node
## Проба шахты ч.5 (заход 2026-12-07): глубинные жилы в 6 зонах, фонари,
## клетки жил на живых клетках, добыча глубокой руды, газовый карман -> яд.
## Запуск: godot --headless --path . res://tests/mine_probe.tscn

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


func _check_zone_cells(m: Node, zone_id: String, nodes: Array, label: String) -> void:
	var bad: Array[String] = []
	for n in nodes:
		var cell: Vector2i = m.ground.local_to_map((n as Node2D).global_position)
		if not m.current_bounds.has_point(cell):
			bad.append("вне границ %s" % str(cell))
		elif m._grid_walls.has(cell):
			bad.append("в стене %s" % str(cell))
	check(bad.is_empty(), "mine: %s %s на живых клетках (%s)" % [label, zone_id, str(bad)])


func _run() -> void:
	var m := _spawn_main()
	await _wait(5)
	check(m.mine_overhaul != null, "mine: узел MineOverhaulSystem создан")

	# 1) Глубинные жилы: счётчики по зонам.
	var deep_zones := {"mine_depths": 3, "mine_depth_3": 4, "mine_depth_4": 5,
		"mine_depth_5": 5, "gloam_grove": 3, "abyss_rift": 4}
	for zone_id in deep_zones.keys():
		m.load_zone(zone_id, Vector2i(48, 36))
		await _wait(3)
		var nodes: Array = m.mine_overhaul._nodes
		check(nodes.size() == int(deep_zones[zone_id]),
			"mine: глубокие жилы %s — %d/%d" % [zone_id, nodes.size(), int(deep_zones[zone_id])])
		_check_zone_cells(m, zone_id, nodes, "жилы")

	# 2) Фонари: 17 штук на 5 ярусах (4+3+4+3+3).
	var lantern_counts := {"mine": 4, "mine_depths": 3, "mine_depth_3": 4,
		"mine_depth_4": 3, "mine_depth_5": 3}
	var total_lanterns := 0
	for zone_id in lantern_counts.keys():
		m.load_zone(zone_id, Vector2i(48, 36))
		await _wait(3)
		var decors: Array = m.mine_overhaul._decor_nodes
		total_lanterns += decors.size()
		check(decors.size() == int(lantern_counts[zone_id]),
			"mine: фонари %s — %d/%d" % [zone_id, decors.size(), int(lantern_counts[zone_id])])
	check(total_lanterns == 17, "mine: всего фонарей 17 (получено %d)" % total_lanterns)

	# 3) Добыча глубокой руды: кирка тира 2 вскрывает жилу mine_depths.
	m.load_zone("mine_depths", Vector2i(16, 16))
	await _wait(3)
	Inventory.add_item("pick_tempered_iron", 1)
	Inventory.equip("pick_tempered_iron")
	var vein: Node2D = null
	for n in m.mine_overhaul._nodes:
		vein = n
		break
	check(vein != null, "mine: жила в mine_depths найдена")
	if vein != null:
		# Герой у жилы; сначала тот же путь через try_interact (фолбэк
		# после интерактивов), затем добиваем напрямую через try_mine_near.
		m.player.global_position = (vein as Node2D).global_position + Vector2(30, 0)
		check(m.try_interact(), "mine: try_interact у жилы возвращает true")
		var bag_before := Inventory.get_bag().duplicate()
		for i in 6:
			m.mine_overhaul.try_mine_near(m, m.player.global_position)
			await _wait(2)
			if not is_instance_valid(vein):
				break
		var got_deep := false
		for oid in ItemCatalogCore.get_ids_by_category("ore"):
			var sid := String(oid)
			if sid.begins_with("ore_deep_") and int(Inventory.get_bag().get(sid, 0)) > int(bag_before.get(sid, 0)):
				got_deep = true
		check(got_deep, "mine: из глубокой жилы добыта глубокая руда")

	# 4) Слабая кирка не вскрывает жилу тира 2.
	m.load_zone("mine_depths", Vector2i(16, 16))
	await _wait(3)
	Inventory.unequip("tool")
	Inventory.add_item("pickaxe_wood", 1)
	Inventory.equip("pickaxe_wood")
	var vein2: Node2D = null
	for n in m.mine_overhaul._nodes:
		vein2 = n
		break
	if vein2 != null:
		m.player.global_position = (vein2 as Node2D).global_position + Vector2(30, 0)
		var hits_before: int = int(vein2.get_meta("hits_left"))
		m.mine_overhaul.try_mine_near(m, m.player.global_position)
		await _wait(2)
		check(int(vein2.get_meta("hits_left")) == hits_before,
			"mine: кирка тира 1 не бьёт жилу тира 2 (ударов осталось %d)" % hits_before)
