extends Node
## Part 2: топор Фёдора (story_01), подсказка о свете в глубокой шахте,
## порядок загрузки сейва и dig_stone, повторная сверка данных карты/стока.
## Живой проект, main.tscn.
## Запуск: godot --headless --path . res://tests/part2_probe.tscn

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

	# ---------- 1. Топор Фёдора ----------
	check(Inventory.get_count("tool_axe") == 0, "part2 axe: no axe at start (gold 35 < axe 40)")
	var started: bool = StoryQuests.start_quest("story_01")
	await _wait(2)
	check(started, "part2 axe: story_01 starts")
	check(Inventory.get_count("tool_axe") == 1, "part2 axe: Fyodor gives father's axe on story_01 start")
	StoryQuests.start_quest("story_01")
	await _wait(2)
	check(Inventory.get_count("tool_axe") == 1, "part2 axe: no duplicate axe")
	var lines: Array = StoryQuests.get_dialogue("story_01", "intro")
	var has_axe_line := false
	for l in lines:
		if String(Dictionary(l).get("text", "")).contains("топор отца"):
			has_axe_line = true
	check(has_axe_line, "part2 axe: intro dialogue mentions father's axe")

	# ---------- 2. Подсказка о свете в шахте ----------
	check(not main._mine_light_warning_needed("mine_depths"), "part2 light: no warning in mine_depths (0.55)")
	check(not main._mine_light_warning_needed("village"), "part2 light: no warning in village")
	check(main._mine_light_warning_needed("mine_depth_3"), "part2 light: warning needed in mine_depth_3 without light")
	check(main._mine_light_warning_needed("mine_depth_5"), "part2 light: warning needed in mine_depth_5 without light")
	Inventory.add_item("torch_resin", 1)
	check(not main._mine_light_warning_needed("mine_depth_5"), "part2 light: no warning with torch in bag")
	Inventory.remove_item("torch_resin", 1)
	main._buffs["torch_resin"] = {"light": 1.25, "until": main._now_abs_minutes() + 5.0}
	check(not main._mine_light_warning_needed("mine_depth_5"), "part2 light: no warning with active light buff")
	main._buffs.clear()
	main._spell_light_until = main._now_sec() + 60.0
	check(not main._mine_light_warning_needed("mine_depth_5"), "part2 light: no warning with seal light active")
	main._spell_light_until = 0.0
	main.load_zone("mine_depth_5", Vector2i(47, 69))
	await _wait(2)
	check(main.current_zone == "mine_depth_5", "part2 light: entered mine_depth_5")
	check(main._mine_light_warning_needed("mine_depth_5"), "part2 light: warning still needed after entry without light")

	# ---------- 3. Порядок загрузки: сломанный dig_stone не блокирует после load ----------
	main.load_zone("mine", Vector2i(47, 69))
	await _wait(2)
	var dig_keys: Array = main._dig_nodes.keys()
	check(not dig_keys.is_empty(), "part2 dig: mine has dig_stone cells")
	var dig_cell: Vector2i = dig_keys[0]
	print("part2 dig: breaking cell ", dig_cell, " in mine")
	Mining.load_data({"broken_dig": {"mine:%s" % str(dig_cell): true}})
	var saved_ok: bool = main.save_game()
	check(saved_ok, "part2 dig: save_game writes save with broken dig")
	# Свежая загрузка: Mining пуст, зона перестраивается из сейва.
	Mining.load_data({})
	var loaded_ok: bool = main.load_game()
	await _wait(3)
	check(loaded_ok and main.current_zone == "mine", "part2 dig: load_game returns to mine")
	check(not main._dig_nodes.has(dig_cell), "part2 dig: broken cell has no dig node after load")
	check(not main._grid_walls.has(dig_cell), "part2 dig: broken cell is not a wall after load")

	# ---------- 4. Данные карты/стока (повторная сверка part 2) ----------
	var dirt_ok := false
	for r in MapLayout.ROAD_RECTS.get("village", []):
		if String(r.get("tile", "")) == "dirt" and int(r.get("x1", 0)) == 33 and int(r.get("y1", 0)) == 25 and int(r.get("x2", 0)) == 45 and int(r.get("y2", 0)) == 27:
			dirt_ok = true
	check(dirt_ok, "part2 map: village dirt rect is {33,25-45,27}")
	var gold_ok := true
	for d in (GuildData.DEPOSITS.get("mine_depth_3", []) as Array):
		if String(d.get("type", "")) == "gold_ore_node" and int(d.get("x", 0)) != 92:
			gold_ok = false
	check(gold_ok, "part2 map: mine_depth_3 gold cluster on wall x=92")
	var tom_has_knife := false
	for entry in (Merchants.MERCHANTS[&"tom"].get("stock", []) as Array):
		if String(entry.get("id", "")) == "skinning_knife" and String(entry.get("rank", "")) == "F":
			tom_has_knife = true
	check(tom_has_knife, "part2 stock: Tom sells skinning_knife from rank F")
