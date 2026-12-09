extends Node
## Живой прогон рубки леса и задания f_supplies новым способом:
## топор в руке → срубить живые деревья в forest → 8 древесины →
## взять f_supplies на доске → сдать. Пней wood_node нет.
## Запуск: godot --headless --path . res://tests/tree_chop_probe.tscn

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


func _find_tree(main: Node) -> Node:
	var trees: Dictionary = main.get("_trees")
	var best: Node = null
	var best_clearance := -1.0
	for cell in trees.keys():
		var rec: Dictionary = trees[cell]
		var n := rec.get("node") as Node2D
		if n == null or not is_instance_valid(n):
			continue
		var clearance := 9999.0
		for other in get_tree().get_nodes_in_group("interactables"):
			clearance = minf(clearance, n.global_position.distance_to((other as Node2D).global_position))
		for other in get_tree().get_nodes_in_group("resource_nodes"):
			clearance = minf(clearance, n.global_position.distance_to((other as Node2D).global_position))
		if clearance > best_clearance:
			best_clearance = clearance
			best = n
	return best


func _run() -> void:
	TimeSystem.frozen = true
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	add_child(main)
	await _wait(5)
	var player = main.player

	# Пней wood_node нет ни в одной зоне.
	var stumps := 0
	for zone in GuildData.DEPOSITS.keys():
		for d in GuildData.DEPOSITS[zone]:
			if String(d.get("type", "")) == "wood_node":
				stumps += 1
	check(stumps == 0, "chopping: no wood_node stumps in any zone (stumps=%d)" % stumps)

	# В лес, топор в руку.
	main.load_zone("forest", Vector2i(4, 23))
	await _wait(3)
	player = main.player
	Inventory.add_item("tool_axe")
	check(main.toggle_equip("tool_axe"), "chopping: tool_axe equips into the hand slot")
	check(main.get_active_hand_item() == "tool_axe", "chopping: active hand is tool_axe")
	check(String(main.get_hand_mode()) == "axe", "chopping: hand mode is axe")

	# Рубим деревья, пока не наберётся 8 древесины для f_supplies.
	var guard := 0
	while Inventory.get_count("wood") < 8 and guard < 12:
		guard += 1
		var tree := _find_tree(main)
		if tree == null:
			break
		player.global_position = tree.global_position + Vector2(-52, 0)
		await _wait(2)
		var before: int = Inventory.get_count("wood")
		for attempt in 8:
			if not is_instance_valid(tree):
				break
			player.try_action()
			await _wait(25)
			if Inventory.get_count("wood") > before:
				break
	check(Inventory.get_count("wood") >= 8, "chopping: 8 wood felled from live trees (got %d, trees used=%d)" % [Inventory.get_count("wood"), guard])

	# Задание доски f_supplies (wood:8) — берём и сдаём добытым лесом.
	var gold_before: int = main.gold
	check(main.accept_quest("f_supplies"), "quest: f_supplies can be taken at rank F")
	check(main.quest_ready("f_supplies"), "quest: f_supplies ready with chopped wood")
	var wood_before_turnin: int = Inventory.get_count("wood")
	check(main.turn_in_quest("f_supplies"), "quest: f_supplies turns in")
	check(Inventory.get_count("wood") == wood_before_turnin - 8, "quest: turn-in consumed exactly 8 wood (had %d, left %d)" % [wood_before_turnin, Inventory.get_count("wood")])
	check(main.gold == gold_before + 30, "quest: f_supplies paid 30 gold")

	# Деревня — защищённая зона: удар по дереву отклоняется.
	main.load_zone("village", Vector2i(18, 56))
	await _wait(3)
	player = main.player
	var rejected := [false]
	Events.tree_chop_rejected.connect(func(_reason: String) -> void: rejected[0] = true)
	var vtree := _find_tree(main)
	check(vtree != null, "village: trees exist but are protected")
	if vtree != null:
		player.global_position = vtree.global_position + Vector2(-52, 0)
		await _wait(2)
		main.try_chop_nearest_tree()
		await _wait(2)
	check(rejected[0], "chopping: village trees reject chopping")
