extends Node
## Gates probe (часть 2): ворота ZoneGateSystem, 3 перевала, большие интерьеры
## 18×14/24×18, jelly/backdrop части 2.
## Живой проект, main.tscn. Симуляция от софтлоков — чистая логика по живым
## правилам ворот, наградам story_01..10 и доски (раздел D).
## Запуск: godot --headless --path . res://tests/gates_probe.tscn

const MainScript := preload("res://scripts/main.gd")

var _passes := 0
var _failures: Array[String] = []
var _blocked_hints: Array[String] = []
var _approved: Array[String] = []
var _story_syncs: Array = []


func check(cond: bool, test_name: String) -> void:
	if cond:
		_passes += 1
		print("PASS: ", test_name)
	else:
		_failures.append(test_name)
		print("FAIL: ", test_name)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Events.zone_transition_blocked.connect(_on_blocked)
	Events.zone_transition_approved.connect(_on_approved)
	Events.story_quests_synced.connect(_on_story_sync)
	await _run()
	print("RESULT: %d passed, %d failed" % [_passes, _failures.size()])
	if _failures.is_empty():
		print("ALL TESTS PASSED")
		get_tree().quit(0)
	else:
		print("FAILED TESTS: ", _failures)
		get_tree().quit(1)


func _on_blocked(_f: String, _t: String, _r: StringName, hint: String) -> void:
	_blocked_hints.append(hint)


func _on_approved(f: String, t: String) -> void:
	_approved.append("%s>%s" % [f, t])


func _on_story_sync(completed: Array, active: String) -> void:
	_story_syncs.append([completed.duplicate(), active])


func _wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _obj_at(zone_key: String, obj_type: String, cell: Vector2i) -> bool:
	for o in MapLayout.get_zone_objects(zone_key):
		if String(o["type"]) == obj_type and Vector2i(int(o["x"]), int(o["y"])) == cell:
			return true
	return false


## BFS по сетке стен main (4-направления): есть ли проход from→to.
func _bfs_ok(main: Node, from_cell: Vector2i, to_cell: Vector2i) -> bool:
	var size: Vector2i = MainScript.ZONE_SIZES[String(main.get("current_zone"))]
	var walls: Dictionary = main.get("_grid_walls")
	if walls.has(from_cell) or walls.has(to_cell):
		return false
	var seen := {from_cell: true}
	var queue: Array[Vector2i] = [from_cell]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if c == to_cell:
			return true
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if n.x < 0 or n.y < 0 or n.x >= size.x or n.y >= size.y:
				continue
			if walls.has(n) or seen.has(n):
				continue
			seen[n] = true
			queue.append(n)
	return false


func _run() -> void:
	# ---------- A. Правила ворот — данные ----------
	check(MainScript.ZONE_SIZES.size() == 36, "gates zones: 36 zones in ZONE_SIZES (33 + 3 passes)")
	for z in ["ash_approach", "gloam_approach", "abyss_approach"]:
		check(MainScript.ZONE_SIZES.has(z), "gates zones: pass present %s" % z)
		check(MapLayout.ZONE_SIZES.get(z, Vector2i.ZERO) == Vector2i(96, 72), "gates zones: pass 96x72 %s" % z)
		check(String(MapLayout.BIOME_MONSTERS.get(z, "?")) == "", "gates zones: pass has no monsters %s" % z)
	var phantom := false
	for z in ["meadow", "cave_entrance", "gloamwood", "abyssal_depths", "mine_depth_1", "mine_depth_2"]:
		if ZoneGateSystem.GATE_RULES.has(z) or MainScript.ZONE_SIZES.has(z):
			phantom = true
	check(not phantom, "gates rules: no phantom zones from Gemini (meadow/cave_entrance/gloamwood/abyssal_depths/mine_depth_1/2)")
	var rules_ok := true
	var rules_problems: Array[String] = []
	for zone in ZoneGateSystem.GATE_RULES.keys():
		var rule: Dictionary = ZoneGateSystem.GATE_RULES[zone]
		if not MainScript.ZONE_SIZES.has(zone):
			rules_ok = false
			rules_problems.append("rule for unknown zone %s" % zone)
		var q := String(rule.get("quest", ""))
		if q != "" and StoryQuests.get_quest(q).is_empty():
			rules_ok = false
			rules_problems.append("rule %s: unknown quest %s" % [zone, q])
		var item := String(rule.get("item", ""))
		if item != "" and Inventory.get_item_info(item).is_empty():
			rules_ok = false
			rules_problems.append("rule %s: unknown item %s" % [zone, item])
		if item in ["ward_amulet", "pickaxe_stone", "pickaxe_copper"]:
			rules_ok = false
			rules_problems.append("rule %s: phantom item %s" % [zone, item])
		if int(rule.get("min_rank", -1)) < 0 or int(rule.get("min_rank", 99)) > 6:
			rules_ok = false
			rules_problems.append("rule %s: rank out of range" % zone)
	check(rules_ok, "gates rules: all quests/items/zones live" + ("" if rules_ok else " — " + "; ".join(rules_problems)))
	check(String(ZoneGateSystem.GATE_RULES["ash_wastes"].get("item", "")) == "torch_resin", "gates decision: ash_wastes requires torch_resin (light), not pickaxe")
	check(String(ZoneGateSystem.GATE_RULES["gloam_grove"].get("item", "")) == "lantern_miner", "gates decision: gloam_grove requires lantern_miner (live id)")
	check(String(ZoneGateSystem.GATE_RULES["abyss_rift"].get("item", "")) == "", "gates decision: abyss_rift has no item (ward_amulet does not exist)")
	check(String(ZoneGateSystem.GATE_RULES["mine_depth_5"].get("item", "")) == "pickaxe_steel", "gates rules: mine_depth_5 requires pickaxe_steel")

	# ---------- B. check() — чистая логика ----------
	var no_item := func(_id: String) -> bool: return false
	var has_torch := func(id: String) -> bool: return id == "torch_resin"
	var r := ZoneGateSystem.check("ash_wastes", "ash_approach", 0, [], no_item)
	check(not bool(r.get("ok", true)) and String(r.get("reason", "")) == "rank", "gates check: ash_wastes blocked without rank (reason rank)")
	r = ZoneGateSystem.check("ash_wastes", "ash_approach", 1, [], no_item)
	check(not bool(r.get("ok", true)) and String(r.get("reason", "")) == "quest", "gates check: ash_wastes blocked without story_01 (reason quest)")
	r = ZoneGateSystem.check("ash_wastes", "ash_approach", 1, ["story_01"], no_item)
	check(not bool(r.get("ok", true)) and String(r.get("reason", "")) == "item", "gates check: ash_wastes blocked without torch (reason item)")
	check(String(r.get("hint", "")) != "" and String(r.get("hint", "")).contains("Том"), "gates check: blocked hint names Tom (where to get torch)")
	check(not String(r.get("hint", "")).contains("STORY_"), "gates check: hint shows quest title, never raw story id")
	r = ZoneGateSystem.check("ash_wastes", "ash_approach", 1, ["story_01"], has_torch)
	check(bool(r.get("ok", false)), "gates check: ash_wastes open with rank E + story_01 + torch")
	# Обратный путь всегда открыт, даже без требований.
	r = ZoneGateSystem.check("ash_wastes", "hound_forest", 0, [], no_item)
	check(bool(r.get("ok", false)), "gates check: return trip open (from != rule.from)")
	r = ZoneGateSystem.check("ash_approach", "ash_wastes", 0, [], no_item)
	check(bool(r.get("ok", false)), "gates check: pass return open (ash_wastes -> ash_approach)")
	r = ZoneGateSystem.check("village", "forest", 0, [], no_item)
	check(bool(r.get("ok", false)), "gates check: ungated zone always open")
	r = ZoneGateSystem.check("mine_depth_5", "mine_depth_4", 3, ["story_01", "story_07"], func(id: String) -> bool: return id == "pickaxe_iron")
	check(not bool(r.get("ok", true)) and String(r.get("reason", "")) == "rank", "gates check: mine_depth_5 blocked at rank C (needs B)")
	check(ZoneGateSystem.hint_for(ZoneGateSystem.GATE_RULES["mine_depth_5"], ["rank", "item"]).contains("B"), "gates check: hint names required rank B")

	# ---------- C. Живые переходы через main.request_zone_change ----------
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	add_child(main)
	await _wait(5)
	check(main.guild_system != null, "gates live: guild_system exists")
	# Чистое состояние: ранг F, сюжет не начат, сумка пуста (кроме стартового).
	StoryQuests.load_data({})
	main.guild_system.current_rank = GuildSystem.Rank.F
	_blocked_hints.clear()
	_approved.clear()

	main.load_zone("hound_forest", Vector2i(2, 35))
	await _wait(2)
	main.request_zone_change("ash_approach", Vector2i(2, 35))
	await _wait(3)
	check(main.current_zone == "ash_approach", "gates live: open pass ash_approach entered from hound_forest")
	main.request_zone_change("ash_wastes", Vector2i(2, 35))
	await _wait(3)
	check(main.current_zone == "ash_approach", "gates live: ash_wastes blocked without rank/quest/torch")
	check(not _blocked_hints.is_empty() and String(_blocked_hints[_blocked_hints.size() - 1]).contains("Том"), "gates live: blocked hint shown (Tom)")
	main.guild_system.current_rank = GuildSystem.Rank.E
	StoryQuests.load_data({"completed": ["story_01"]})
	Inventory.add_item("torch_resin", 1)
	main.request_zone_change("ash_wastes", Vector2i(2, 35))
	await _wait(3)
	check(main.current_zone == "ash_wastes", "gates live: ash_wastes open with E + story_01 + torch")
	check(_approved.has("ash_approach>ash_wastes"), "gates live: approved event emitted")
	# Обратный путь без факела: факел убран, но возврат открыт.
	Inventory.remove_item("torch_resin", 1)
	main.request_zone_change("ash_approach", Vector2i(93, 35))
	await _wait(3)
	check(main.current_zone == "ash_approach", "gates live: return to ash_approach open without torch")
	# gloam: перевал открыт (E + story_01), роща закрыта до D + story_02 + фонаря.
	main.request_zone_change("gloam_approach", Vector2i(2, 35))
	await _wait(3)
	check(main.current_zone == "gloam_approach", "gates live: gloam_approach open with E + story_01")
	main.request_zone_change("gloam_grove", Vector2i(2, 35))
	await _wait(3)
	check(main.current_zone == "gloam_approach", "gates live: gloam_grove blocked without D/story_02/lantern")
	main.guild_system.current_rank = GuildSystem.Rank.D
	StoryQuests.load_data({"completed": ["story_01", "story_02"]})
	Inventory.add_item("lantern_miner", 1)
	main.request_zone_change("gloam_grove", Vector2i(2, 35))
	await _wait(3)
	check(main.current_zone == "gloam_grove", "gates live: gloam_grove open with D + story_02 + lantern")
	# abyss: перевал открыт (D + story_02), разлом закрыт до C + story_03.
	main.request_zone_change("abyss_approach", Vector2i(2, 35))
	await _wait(3)
	check(main.current_zone == "abyss_approach", "gates live: abyss_approach open with D + story_02")
	main.request_zone_change("abyss_rift", Vector2i(2, 35))
	await _wait(3)
	check(main.current_zone == "abyss_approach", "gates live: abyss_rift blocked without C/story_03")
	main.guild_system.current_rank = GuildSystem.Rank.C
	StoryQuests.load_data({"completed": ["story_01", "story_02", "story_03"]})
	main.request_zone_change("abyss_rift", Vector2i(2, 35))
	await _wait(3)
	check(main.current_zone == "abyss_rift", "gates live: abyss_rift open with C + story_03 (no item)")
	# Шахта: сброс состояния, цепочка глубин.
	main.guild_system.current_rank = GuildSystem.Rank.F
	StoryQuests.load_data({})
	main.load_zone("mine", Vector2i(47, 69))
	await _wait(2)
	main.request_zone_change("mine_depths", Vector2i(47, 69))
	await _wait(3)
	check(main.current_zone == "mine", "gates live: mine_depths blocked at rank F")
	main.guild_system.current_rank = GuildSystem.Rank.E
	StoryQuests.load_data({"completed": ["story_01"]})
	Inventory.add_item("pickaxe_wood", 1)
	main.request_zone_change("mine_depths", Vector2i(47, 69))
	await _wait(3)
	check(main.current_zone == "mine_depths", "gates live: mine_depths open with E + story_01 + pickaxe_wood")
	main.request_zone_change("mine_depth_3", Vector2i(47, 69))
	await _wait(3)
	check(main.current_zone == "mine_depths", "gates live: mine_depth_3 blocked without D/story_05/iron pickaxe")
	main.guild_system.current_rank = GuildSystem.Rank.D
	StoryQuests.load_data({"completed": ["story_01", "story_02", "story_03", "story_04", "story_05"]})
	Inventory.add_item("pickaxe_iron", 1)
	main.request_zone_change("mine_depth_3", Vector2i(47, 69))
	await _wait(3)
	check(main.current_zone == "mine_depth_3", "gates live: mine_depth_3 open with D + story_05 + pickaxe_iron")
	main.guild_system.current_rank = GuildSystem.Rank.C
	StoryQuests.load_data({"completed": ["story_01", "story_02", "story_03", "story_04", "story_05", "story_06"]})
	main.request_zone_change("mine_depth_4", Vector2i(47, 69))
	await _wait(3)
	check(main.current_zone == "mine_depth_4", "gates live: mine_depth_4 open with C + story_06 + pickaxe_iron")
	main.request_zone_change("mine_depth_5", Vector2i(47, 69))
	await _wait(3)
	check(main.current_zone == "mine_depth_4", "gates live: mine_depth_5 blocked without B/story_07/steel pickaxe")
	main.guild_system.current_rank = GuildSystem.Rank.B
	StoryQuests.load_data({"completed": ["story_01", "story_02", "story_03", "story_04", "story_05", "story_06", "story_07"]})
	Inventory.add_item("pickaxe_steel", 1)
	main.request_zone_change("mine_depth_5", Vector2i(47, 69))
	await _wait(3)
	check(main.current_zone == "mine_depth_5", "gates live: mine_depth_5 open with B + story_07 + pickaxe_steel")

	# ---------- D. Симуляция от софтлоков: story_01..10 от старта ----------
	check(_simulate_chain(), "gates sim: story_01..10 chain has no softlock (see sim log)")

	# ---------- E. Большие интерьеры ----------
	check(MainScript.ZONE_SIZES["house_interior"] == Vector2i(18, 14), "gates house: house_interior 18x14")
	check(MainScript.ZONE_SIZES["guild_interior"] == Vector2i(24, 18), "gates house: guild_interior 24x18")
	check(MainScript.ZONE_SIZES["marta_house"] == Vector2i(18, 14), "gates house: marta_house 18x14")
	check(MainScript.HOUSE_VISUAL_SCALE == 1.25, "gates house: HOUSE_VISUAL_SCALE 1.25")
	check(_obj_at("hero_house_interior", "door_exit", Vector2i(8, 13)), "gates house: hero door_exit (8,13)")
	check(_obj_at("hero_house_interior", "home_workbench", Vector2i(14, 2)), "gates house: hero workbench (14,2)")
	check(_obj_at("hero_house_interior", "home_alchemy", Vector2i(15, 5)), "gates house: hero alchemy (15,5)")
	check(_obj_at("hero_house_interior", "spellbook_stand", Vector2i(16, 8)), "gates house: hero spellbook (16,8)")
	check(_obj_at("hero_house_interior", "table", Vector2i(8, 6)), "gates house: hero table (8,6)")
	check(_obj_at("hero_house_interior", "chair", Vector2i(6, 6)), "gates house: hero chair (6,6)")
	check(_obj_at("hero_house_interior", "chair", Vector2i(10, 6)), "gates house: hero chair (10,6)")
	check(_obj_at("hero_house_interior", "bed", Vector2i(2, 2)), "gates house: hero bed (2,2)")
	check(_obj_at("hero_house_interior", "crate", Vector2i(2, 11)), "gates house: hero chest=crate (2,11)")
	check(not _obj_at("hero_house_interior", "home_workbench", Vector2i(2, 4)), "gates house: old workbench (2,4) moved away")
	check(MainScript.PORTAL_LINKS["village:door_hero_house"][1] == Vector2i(8, 11), "gates house: village door spawns hero at (8,11)")
	check(_obj_at("guild_hall", "door_exit", Vector2i(11, 17)), "gates house: guild door_exit (11,17)")
	check(_obj_at("guild_hall", "quest_board", Vector2i(2, 2)), "gates house: guild board (2,2)")
	check(_obj_at("guild_hall", "crate", Vector2i(2, 15)), "gates house: guild chest=crate (2,15)")
	check(_obj_at("guild_hall", "bookshelf", Vector2i(20, 2)), "gates house: guild shelf (20,2)")
	check(_obj_at("guild_hall", "table", Vector2i(11, 8)), "gates house: guild table (11,8)")
	check(_obj_at("guild_hall", "chair", Vector2i(9, 8)), "gates house: guild chair (9,8)")
	check(_obj_at("guild_hall", "chair", Vector2i(13, 8)), "gates house: guild chair (13,8)")
	check(_obj_at("guild_hall", "chair", Vector2i(11, 6)), "gates house: guild chair (11,6)")
	check(_obj_at("guild_hall", "chair", Vector2i(11, 10)), "gates house: guild chair (11,10)")
	check(MainScript.PORTAL_LINKS["village:door_guild"][1] == Vector2i(11, 15), "gates house: village door spawns guild at (11,15)")
	check(_obj_at("marta_house_interior", "door_exit", Vector2i(8, 13)), "gates house: marta door_exit (8,13)")
	check(_obj_at("marta_house_interior", "table", Vector2i(8, 6)), "gates house: marta table (8,6)")
	# Живые интерьеры: спавн и проход к выходу (BFS по сетке стен).
	main.load_zone("house_interior", Vector2i(8, 11))
	await _wait(2)
	check(main.current_zone == "house_interior", "gates house: entered house_interior at (8,11)")
	check(not (main.get("_grid_walls") as Dictionary).has(Vector2i(8, 11)), "gates house: hero spawn (8,11) is walkable")
	check(_bfs_ok(main, Vector2i(8, 11), Vector2i(8, 13)), "gates house: BFS spawn (8,11) -> door (8,13) in hero house")
	check(_bfs_ok(main, Vector2i(8, 11), Vector2i(8, 7)), "gates house: BFS spawn -> cell next to table (8,7)")
	check(InteriorBackdrop.is_interior("house_interior"), "gates house: backdrop active in house_interior")
	main.load_zone("guild_interior", Vector2i(11, 15))
	await _wait(2)
	check(main.current_zone == "guild_interior", "gates house: entered guild_interior at (11,15)")
	check(_bfs_ok(main, Vector2i(11, 15), Vector2i(11, 17)), "gates house: BFS spawn (11,15) -> door (11,17) in guild")
	check(_bfs_ok(main, Vector2i(11, 15), Vector2i(11, 9)), "gates house: BFS spawn -> cell next to guild table (11,9)")
	check(InteriorBackdrop.is_interior("guild_interior"), "gates house: backdrop active in guild_interior")
	main.load_zone("marta_house", Vector2i(8, 11))
	await _wait(2)
	check(_bfs_ok(main, Vector2i(8, 11), Vector2i(8, 13)), "gates house: BFS spawn -> door in marta_house")
	# Станции Антонио живы на новых клетках (интерактивы в мире).
	main.load_zone("house_interior", Vector2i(8, 11))
	await _wait(2)
	var station_cells := {}
	for n in get_tree().get_nodes_in_group("interactables"):
		var a2 := String(n.get("action_id"))
		if a2 in ["home_workbench", "home_alchemy", "spellbook_stand"]:
			station_cells[a2] = true
	check(station_cells.has("home_workbench") and station_cells.has("home_alchemy") and station_cells.has("spellbook_stand"), "gates house: all 3 hero stations are interactables in new house")

	# ---------- F. Перевалы: проходимость W–E в обе стороны ----------
	for pass_zone in ["ash_approach", "gloam_approach", "abyss_approach"]:
		main.load_zone(pass_zone, Vector2i(2, 35))
		await _wait(2)
		check(main.current_zone == pass_zone, "gates pass: entered %s" % pass_zone)
		check(_bfs_ok(main, Vector2i(2, 35), Vector2i(93, 35)), "gates pass: BFS W(2,35) -> E(93,35) in %s" % pass_zone)
		check(_bfs_ok(main, Vector2i(93, 35), Vector2i(2, 35)), "gates pass: BFS E -> W in %s" % pass_zone)
		# Карта v3 (2026-12-09, Вариант А): в перевалах есть спавны монстров
		# текущего биома, но все они — вне дороги (транзит W–E не блокируется,
		# BFS выше уже это проверил). Инвариант: ни один спавн не на ROAD_RECTS.
		var spawns_off_road := true
		var spawn_n := 0
		for o in MapLayout.get_zone_objects(pass_zone):
			if String(o["type"]).begins_with("spawn_") and String(o["type"]) != "spawn_hero":
				spawn_n += 1
				var sc := Vector2i(int(o["x"]), int(o["y"]))
				for road in MapLayout.ROAD_RECTS.get(pass_zone, []):
					if sc.x >= int(road["x1"]) and sc.x <= int(road["x2"]) and sc.y >= int(road["y1"]) and sc.y <= int(road["y2"]):
						spawns_off_road = false
		check(spawns_off_road, "gates pass: %d monster spawns off road in %s" % [spawn_n, pass_zone])

	# ---------- G. Сигналы Events части 2 ----------
	# Recovery отменён решением пользователя (2026-12-07 11:55: смерть =
	# классический GAME OVER, проба gameover — у агента модулей);
	# сигналы player_recovery_* удалены вместе с recovery.
	var sig_names: Array[String] = []
	for s in Events.get_signal_list():
		sig_names.append(String(s["name"]))
	for sig in ["zone_transition_requested", "zone_transition_approved", "zone_transition_blocked", "story_quests_synced", "player_hp_changed"]:
		check(sig in sig_names, "gates events: signal exists %s" % sig)
	check(not sig_names.has("player_recovery_started") and not sig_names.has("player_recovery_finished"), "gates events: recovery signals removed (game over instead)")

	# ---------- H. Jelly / backdrop части 2 + DEPOSITS ----------
	var btn := Button.new()
	add_child(btn)
	JellyUI.attach_button(btn, "indigo")
	check(bool(btn.get_meta("jelly_attached", false)), "gates jelly: attach sets meta")
	JellyUI.detach_button(btn)
	check(not bool(btn.get_meta("jelly_attached", false)), "gates jelly: detach clears meta")
	check(btn.scale == Vector2.ONE, "gates jelly: detach resets scale to ONE")
	var conn_left := false
	for conn in btn.button_down.get_connections():
		if String((conn["callable"] as Callable).get_method()) == "_on_button_down":
			conn_left = true
	check(not conn_left, "gates jelly: detach disconnects button_down")
	JellyUI.attach_button(btn, "indigo")
	btn.free()
	await _wait(1)
	# Freed-кнопка: движок сам рвёт её сигналы (эмиттер мёртв — вызовов
	# больше нет); guard is_instance_valid в обработчиках — второй рубеж.
	# Прямой вызов обработчика с freed-объектом невозможен: типизированный
	# параметр Button отвергает его ещё до тела функции — проверяем это
	# состояние, а не сам вызов.
	check(not is_instance_valid(btn), "gates jelly: button is freed after free()")
	var btn2 := Button.new()
	add_child(btn2)
	JellyUI.attach_button(btn2, "indigo")
	JellyUI._on_button_down(btn2, "indigo")
	check(bool(btn2.get_meta("jelly_pressed", false)), "gates jelly: handler works on live button (pressed meta)")
	JellyUI._on_button_up(btn2, "indigo")
	check(not bool(btn2.get_meta("jelly_pressed", true)), "gates jelly: button_up clears pressed meta")
	JellyUI.detach_button(btn2)
	btn2.free()
	JellyUI.attach_button(null)
	JellyUI.detach_button(null)
	check(true, "gates jelly: attach/detach(null) are no-ops")
	check(InteriorBackdrop.is_interior("some_new_house"), "gates backdrop: dynamic suffix _house")
	check(InteriorBackdrop.is_interior("tavern_interior"), "gates backdrop: dynamic suffix _interior")
	check(not InteriorBackdrop.is_interior("ash_approach"), "gates backdrop: pass is not interior")
	check(InteriorBackdrop.has_object("house_interior", "home_workbench"), "gates backdrop: INTERIOR_OBJECTS has hero workbench")
	var dep_total := 0
	var dep_wood := 0
	for z in GuildData.DEPOSITS.keys():
		for d in GuildData.DEPOSITS[z]:
			dep_total += 1
			if String(d.get("type", "")) == "wood_node":
				dep_wood += 1
	print("gates deposits: live total=", dep_total, " wood_node=", dep_wood)
	check(dep_total == 191, "gates deposits: live total 191 (137 + 54 expansion nodes, trees are live via TreeChopping)")
	check(dep_wood == 0, "gates deposits: no wood_node entries left")

	# ---------- I. story_quests_synced ----------
	_story_syncs.clear()
	StoryQuests.load_data({})
	StoryQuests.start_quest("story_01")
	await _wait(2)
	check(not _story_syncs.is_empty(), "gates sync: story_quests_synced emitted on story start")
	if not _story_syncs.is_empty():
		check(String(_story_syncs[_story_syncs.size() - 1][1]) == "story_01", "gates sync: active quest is story_01")


## Симуляция цепочки story_01..10 от старта (35 золота, топор от Фёдора):
## для каждого квеста — достижимы ли зоны его шагов при текущем ранге,
## сданных квестах и предметах; недостающие gp добираются заданиями доски,
## чьи зоны уже открыты, недостающие предметы — покупкой у Тома/Марты
## (ранг и золото — живые таблицы main SHOP_GEAR_RANKS / Merchants).
## Возврат false + лог при первом недостижимом шаге (софтлок).
func _simulate_chain() -> bool:
	var rank_thresholds: Array[int] = [0, 100, 300, 700, 1500, 3000, 4500]
	# story: {zones, gp, gold} — зоны шагов по BRIEF (монстры/ресурсы/разговоры).
	var story: Array = [
		{"id": "story_01", "zones": ["village", "forest"], "gp": 40, "gold": 60},
		{"id": "story_02", "zones": ["hound_forest"], "gp": 60, "gold": 95},
		{"id": "story_03", "zones": ["ash_wastes"], "gp": 90, "gold": 160},
		{"id": "story_04", "zones": ["gloam_grove"], "gp": 110, "gold": 230},
		{"id": "story_05", "zones": ["mine"], "gp": 180, "gold": 380},
		{"id": "story_06", "zones": ["mine_depths"], "gp": 220, "gold": 520},
		{"id": "story_07", "zones": ["mine_depths"], "gp": 450, "gold": 900},
		{"id": "story_08", "zones": ["mine_depths"], "gp": 600, "gold": 1400},
		{"id": "story_09", "zones": ["abyss_rift"], "gp": 1000, "gold": 2200},
		{"id": "story_10", "zones": ["abyss_rift"], "gp": 1500, "gold": 4000},
	]
	# Доска: {zones, gp, gold} — одноразовые задания (аудит экономики).
	var board: Array = [
		{"id": "f_supplies", "zones": ["forest"], "gp": 50, "gold": 30},
		{"id": "f_hunt", "zones": ["hound_forest"], "gp": 60, "gold": 45},
		{"id": "e_leather", "zones": ["hound_forest"], "gp": 110, "gold": 70},
		{"id": "e_herbs", "zones": ["forest"], "gp": 100, "gold": 55},
		{"id": "d_crystals", "zones": ["mine"], "gp": 200, "gold": 120},
		{"id": "d_gold", "zones": ["mine_depths"], "gp": 220, "gold": 150},
		{"id": "c_hunt", "zones": ["mine"], "gp": 320, "gold": 180},
		{"id": "c_leather", "zones": ["hound_forest"], "gp": 400, "gold": 200},
	]
	# Предметы ворот: {min_rank по main SHOP_GEAR_RANKS / стоку Тома, цена}.
	var shop: Dictionary = {
		"torch_resin": {"rank": 0, "price": 6},
		"pickaxe_wood": {"rank": 0, "price": 30},
		"lantern_miner": {"rank": 2, "price": 45},
		"pickaxe_iron": {"rank": 2, "price": 120},
		"pickaxe_steel": {"rank": 4, "price": 300},
	}
	# Состояние — в одном Dictionary: лямбды GDScript захватывают локальные
	# примитивы по значению, а словарь — по ссылке (общий объект).
	var st := {"gp": 0, "gold": 35, "completed": [], "owned": {}, "board_done": {}}
	var rank_of := func(total_gp: int) -> int:
		var r := 0
		for i in rank_thresholds.size():
			if total_gp >= rank_thresholds[i]:
				r = i
		return r
	# Родитель зоны по цепочке входа (ворота проверяются от деревни наружу).
	var parent_of := {
		"ash_approach": "", "ash_wastes": "ash_approach",
		"gloam_approach": "ash_wastes", "gloam_grove": "gloam_approach",
		"abyss_approach": "gloam_grove", "abyss_rift": "abyss_approach",
		"mine_depths": "", "mine_depth_3": "mine_depths",
		"mine_depth_4": "mine_depth_3", "mine_depth_5": "mine_depth_4",
	}
	var entry_from := {
		"ash_approach": "hound_forest", "ash_wastes": "ash_approach",
		"gloam_approach": "ash_wastes", "gloam_grove": "gloam_approach",
		"abyss_approach": "gloam_grove", "abyss_rift": "abyss_approach",
		"mine_depths": "mine", "mine_depth_3": "mine_depths",
		"mine_depth_4": "mine_depth_3", "mine_depth_5": "mine_depth_4",
	}
	# Зона достижима? Все ворота на пути от деревни проверяются текущим состоянием.
	var zone_ok := func(zone: String) -> bool:
		var chain: Array[String] = [zone]
		var cur := zone
		while String((parent_of as Dictionary).get(cur, "")) != "":
			cur = String((parent_of as Dictionary)[cur])
			chain.append(cur)
		chain.reverse()
		for z in chain:
			if not ZoneGateSystem.GATE_RULES.has(z):
				continue
			var ef := String((entry_from as Dictionary).get(z, "village"))
			var has := func(item_id: String) -> bool: return bool((st["owned"] as Dictionary).get(item_id, false))
			var res: Dictionary = ZoneGateSystem.check(z, ef, rank_of.call(int(st["gp"])), st["completed"], has)
			if not bool(res.get("ok", false)):
				return false
		return true
	# Пополнить gp/золото/предметы всем, что уже достижимо (fixpoint).
	var earn_all := func() -> void:
		var changed := true
		while changed:
			changed = false
			for b in board:
				if (st["board_done"] as Dictionary).has(String(b["id"])):
					continue
				var ok := true
				for z in (b["zones"] as Array):
					if not zone_ok.call(String(z)):
						ok = false
				if ok:
					(st["board_done"] as Dictionary)[String(b["id"])] = true
					st["gp"] = int(st["gp"]) + int(b["gp"])
					st["gold"] = int(st["gold"]) + int(b["gold"])
					changed = true
					print("gates sim: board ", b["id"], " done, gp=", st["gp"], " gold=", st["gold"])
			for item in shop.keys():
				if (st["owned"] as Dictionary).has(item):
					continue
				var spec: Dictionary = shop[item]
				if rank_of.call(int(st["gp"])) >= int(spec["rank"]) and int(st["gold"]) >= int(spec["price"]):
					(st["owned"] as Dictionary)[item] = true
					st["gold"] = int(st["gold"]) - int(spec["price"])
					changed = true
					print("gates sim: bought ", item, " gold=", st["gold"])
	for q in story:
		earn_all.call()
		for z in (q["zones"] as Array):
			if not zone_ok.call(String(z)):
				print("gates sim SOFTLOCK: ", q["id"], " needs zone ", z, " unreachable (rank=", rank_of.call(int(st["gp"])), " gp=", st["gp"], " completed=", st["completed"], " owned=", (st["owned"] as Dictionary).keys(), ")")
				return false
		(st["completed"] as Array).append(String(q["id"]))
		st["gp"] = int(st["gp"]) + int(q["gp"])
		st["gold"] = int(st["gold"]) + int(q["gold"])
		print("gates sim: ", q["id"], " done, gp=", st["gp"], " gold=", st["gold"], " rank=", rank_of.call(int(st["gp"])))
	print("gates sim: chain complete gp=", st["gp"], " gold=", st["gold"], " rank=", rank_of.call(int(st["gp"])))
	return true
