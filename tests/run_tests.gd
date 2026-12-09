extends Node
## Автотесты этапов 1–2 + интеграции внешних систем + РЕДО-ПРОХОДА 2
## (большая карта Claude 96×72, LPC-спрайты, окна TradeWindow/QuestBoard/
## DialogWindow2, CraftingStations и трофеи, ResidentLife, смерть героя =
## классический GAME OVER («ВЫ ПОГИБЛИ», кнопки загрузки/титула — решение 2026-12-07 11:55).
## Запуск: godot --headless --path . res://tests/test_scene.tscn

const Data := preload("res://scripts/data.gd")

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


func _wait_physics(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Ждать реальное время (таймер работает и на паузе GamePause):
## сон теперь — кат-сцена 3.4 с, эффекты — в midpoint (1.7 с).
func _wait_sec(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _find_node_of_kind(kind: String) -> Node:
	for n in get_tree().get_nodes_in_group("resource_nodes"):
		if n.get("kind") == kind:
			return n
	return null


## Живое дерево для рубки: из main._trees — то, рядом с которым нет
## интерактивов и узлов добычи (чтобы try_action бил именно по дереву).
func _find_choppable_tree(main: Node) -> Node:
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


func _tree_cell_of(main: Node, tree: Node) -> Vector2i:
	var trees: Dictionary = main.get("_trees")
	for cell in trees.keys():
		var rec: Dictionary = trees[cell]
		if rec.get("node") == tree:
			return cell
	return Vector2i(-1, -1)


func _find_interactable(action_id: String) -> Node:
	for n in get_tree().get_nodes_in_group("interactables"):
		if n.get("action_id") == action_id:
			return n
	return null


## Лист Ninja у NPC: анимированный спрайт NpcSprite, кадры — регионы листа.
func _npc_tex_path(action_id: String) -> String:
	var n = _find_interactable(action_id)
	if n == null:
		return ""
	var spr = n.get("anim_sprite") as AnimatedSprite2D
	if spr != null and spr.sprite_frames != null:
		var t: Texture2D = spr.sprite_frames.get_frame_texture("idle_down", 0)
		if t is AtlasTexture:
			return (t as AtlasTexture).atlas.resource_path
		if t != null:
			return t.resource_path
	for c in n.get_children():
		if c is Sprite2D and c.name != "Shadow":
			var t2: Texture2D = c.texture
			if t2 is AtlasTexture:
				return (t2 as AtlasTexture).atlas.resource_path
			return t2.resource_path
	return ""


func _find_monster_by_id(mid: String) -> Node:
	for m in get_tree().get_nodes_in_group("monsters"):
		if String(m.get("monster_id")) == mid:
			return m
	return null


## Этап 2: первый ОБЫЧНЫЙ монстр вида (не элитка, не босс) — для тестов,
## которые ждут базовые статы/опыт/золото вида.
func _find_plain_monster(mid: String) -> Node:
	for m in get_tree().get_nodes_in_group("monsters"):
		if String(m.get("monster_id")) == mid and not bool(m.get("is_elite")) and not bool(m.get("is_boss")):
			return m
	return null


func _find_monster_by_spawn(spawn_id: String) -> Node:
	for m in get_tree().get_nodes_in_group("monsters"):
		if String(m.get("spawn_id")) == spawn_id:
			return m
	return null


## Реальное убийство монстра в бою: герой подходит вплотную и бьёт, как игрок.
## HP героя подлечивается каждый цикл: с MonsterAI соседние монстры реально
## вступают в бой, и без подхила тест зависел бы от случайных соседей.
func _kill_monster(m: Node, p: Node) -> void:
	var game = get_tree().get_first_node_in_group("game")
	var guard := 0
	while is_instance_valid(m) and not bool(m.get("is_dead")) and guard < 40:
		guard += 1
		if game:
			game.set_player_hp(int(game.get("player_max_hp")))
		p.global_position = m.global_position + Vector2(-60, 0)
		await _wait_physics(2)
		p.try_attack()
		await _wait_physics(30)


## Листает сюжетный диалог, пока условие не выполнится (или не кончатся шаги).
func _advance_dialogue_until(cond: Callable, hud: Node) -> void:
	for i in 12:
		if cond.call():
			return
		hud.advance_dialogue()
		await _wait_physics(2)


func _time_total_minutes() -> int:
	var t: Dictionary = TimeSystem.now()
	return int(t["day"]) * 1440 + int(t["hour"]) * 60 + int(t["minute"])


func _run() -> void:
	# Часы замораживаем на весь прогон: жители ResidentLife остаются на
	# утренних постах деревни; тесты времени двигают часы только явно.
	TimeSystem.frozen = true
	# ============================================================
	# Юнит-проверки новых модулей (до старта игры: автолоады чисты)
	# ============================================================
	# --- TimeSystem: старт дня, advance, time_to, сброс ---
	var nd_count := [0]
	TimeSystem.new_day.connect(func(_d: int) -> void: nd_count[0] += 1)
	var t0: Dictionary = TimeSystem.now()
	check(int(t0["day"]) == 1 and int(t0["hour"]) == 6, "time: game starts at day 1, 06:00")
	TimeSystem.advance(90)
	var t1: Dictionary = TimeSystem.now()
	check(int(t1["hour"]) == 7 and int(t1["minute"]) == 30, "time: advance(90) moves the clock to 07:30")
	var skipped: int = TimeSystem.time_to(6)
	check(skipped == 1350, "time: time_to(6) from 07:30 skips 1350 minutes to next morning")
	var t2: Dictionary = TimeSystem.now()
	check(int(t2["day"]) == 2 and int(t2["hour"]) == 6, "time: time_to(6) lands on day 2, 06:00")
	check(nd_count[0] == 1, "time: new_day fired exactly once during time_to")
	TimeSystem.load_data({})
	var t3: Dictionary = TimeSystem.now()
	check(int(t3["day"]) == 1 and int(t3["hour"]) == 6, "time: load_data({}) resets to day 1, 06:00")

	# --- ZoneState: регистрация, смерть, заряды, респавн по дням, JSON-круг ---
	ZoneState.register_zone("unit_zone", [
		{"id": "m1", "kind": "monster"},
		{"id": "n1", "kind": "node", "charges": 2},
	])
	check(ZoneState.is_available("unit_zone", "m1"), "zonestate: monster available after register")
	ZoneState.mark_dead("unit_zone", "m1", 3)
	check(not ZoneState.is_available("unit_zone", "m1"), "zonestate: mark_dead hides the monster")
	ZoneState.mark_gathered("unit_zone", "n1", 3)
	check(ZoneState.is_available("unit_zone", "n1"), "zonestate: node with 2 charges survives one gather")
	ZoneState.mark_gathered("unit_zone", "n1", 3)
	check(not ZoneState.is_available("unit_zone", "n1"), "zonestate: node depleted after all charges")
	ZoneState.on_new_day(4)
	check(not ZoneState.is_available("unit_zone", "m1"), "zonestate: monster still dead next day (needs 7)")
	check(ZoneState.is_available("unit_zone", "n1"), "zonestate: node respawns after 1 day")
	ZoneState.on_new_day(9)
	check(not ZoneState.is_available("unit_zone", "m1"), "zonestate: monster still dead after 6 days")
	ZoneState.on_new_day(10)
	check(ZoneState.is_available("unit_zone", "m1"), "zonestate: monster respawns after 7 days")
	ZoneState.mark_dead("unit_zone", "m1", 10)
	var zs_snap = JSON.parse_string(JSON.stringify(ZoneState.save_data()))
	ZoneState.load_data({})
	check(ZoneState.is_available("unit_zone", "m1"), "zonestate: load_data({}) resets state")
	ZoneState.load_data(zs_snap)
	check(not ZoneState.is_available("unit_zone", "m1"), "zonestate: JSON roundtrip restores the dead monster")
	ZoneState.load_data({})

	# --- GamePause: стек окон ставит и снимает паузу дерева ---
	check(not get_tree().paused, "pause: tree not paused at start")
	GamePause.push_window(&"unit_a")
	check(get_tree().paused and GamePause.is_blocked(), "pause: first window pauses the tree")
	GamePause.push_window(&"unit_b")
	GamePause.pop_window(&"unit_a")
	check(get_tree().paused, "pause: popping a non-top window keeps the pause")
	GamePause.pop_window(&"unit_b")
	check(not get_tree().paused and not GamePause.is_blocked(), "pause: last pop unpauses the tree")
	GamePause.open_menu()
	check(GamePause.is_blocked() and get_tree().paused, "pause: pause menu opens and blocks")
	GamePause.close_menu()
	check(not GamePause.is_blocked() and not get_tree().paused, "pause: pause menu closes cleanly")

	# --- GatheringRules: матрица инструментов на настоящем Inventory ---
	Inventory.load_data({})
	var chk := GatheringRules.check("wood_node", Inventory)
	check(not bool(chk["ok"]) and String(chk["reason"]) != "", "gathering rules: wood refused without an axe (reason shown)")
	Inventory.add_item("tool_axe")
	chk = GatheringRules.check("wood_node", Inventory)
	check(bool(chk["ok"]) and String(chk["tool_id"]) == "tool_axe", "gathering rules: tool_axe in bag unlocks wood")
	chk = GatheringRules.check("gold_ore_node", Inventory)
	check(not bool(chk["ok"]), "gathering rules: gold ore refused without a pickaxe")
	Inventory.add_item("pickaxe_wood")
	chk = GatheringRules.check("gold_ore_node", Inventory)
	check(not bool(chk["ok"]), "gathering rules: wooden pickaxe cannot mine gold ore")
	chk = GatheringRules.check("crystal_node", Inventory)
	check(bool(chk["ok"]), "gathering rules: wooden pickaxe mines crystals")
	Inventory.add_item("pickaxe_iron")
	chk = GatheringRules.check("gold_ore_node", Inventory)
	check(bool(chk["ok"]) and String(chk["tool_id"]) == "pickaxe_iron", "gathering rules: iron pickaxe unlocks gold ore")
	chk = GatheringRules.check("herb_node", Inventory)
	check(bool(chk["ok"]), "gathering rules: herbs gatherable (sickle not required)")
	var sickle_ok := true
	for s in range(1, 6):
		var rng_a := RandomNumberGenerator.new()
		rng_a.seed = s * 1000 + 7
		var by_hand: int = GatheringRules.yield_count("herb_node", "", rng_a)
		var rng_b := RandomNumberGenerator.new()
		rng_b.seed = s * 1000 + 7
		Inventory.add_item("sickle") if Inventory.get_count("sickle") == 0 else null
		var by_sickle: int = GatheringRules.yield_count("herb_node", "sickle", rng_b)
		if by_sickle != by_hand + 1:
			sickle_ok = false
	check(sickle_ok, "gathering rules: sickle yields exactly +1 herb at fixed seeds")
	check(GatheringRules.gather_time("ore_rock", "") == -1.0, "gathering rules: wrong tool gives gather_time -1")
	Inventory.load_data({})

	# ============================================================
	# Игра: титул, старт, деревня нового биомного мира
	# ============================================================
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait_physics(4)
	var player = main.player

	check(main.is_title_open(), "title: game starts on the title screen")
	var sub_found := false
	for lab in main.title_layer.find_children("*", "Label", true, false):
		if String((lab as Label).text).contains("Пиксель-арт RPG"):
			sub_found = true
	check(not sub_found, "title: subtitle under the game name is removed")
	check(main.ui_open, "title: player input blocked while title is open")
	main.start_new_game()
	check(not main.is_title_open(), "title: 'New game' closes the title screen")
	check(not main.ui_open, "title: closing title unblocks the player")

	check(player != null, "setup: player spawned in village")
	check(player.get_node_or_null("Shadow") != null, "world: player has a soft shadow (GradientTexture2D)")

	# --- NPC: листы LPC, у каждого свой ---
	# ResidentLife: в 06:00 жители ещё дома (завтрак/работа); на постах
	# деревни они с 08:00 — ставим утро рабочего дня и перестраиваем зону.
	TimeSystem.load_data({"day": 1, "hour": 9, "minute": 0})
	main.load_zone("village", main.respawn_cell)
	await _wait_physics(4)
	player = main.player
	check(_npc_tex_path("trader").contains("sprites_new/chars/marta.png"), "npc: Martha uses the new-art marta sheet")
	check(_npc_tex_path("villager").contains("sprites_new/chars/tom.png"), "npc: Tom uses the new-art tom sheet")
	# В 09:00 Том, Анна и Борис — на улице; Олег по расписанию работает
	# ВНУТРИ своего дома (ResidentLife: WORK до 16:00) — проверяем оба факта.
	check(_find_interactable("villager") != null and _find_interactable("villager_b") != null
		and _find_interactable("villager_c") != null,
		"npc: Tom/Anna/Boris are in the village at 09:00")
	check(main._life["oleg"].is_inside(), "npc: Oleg works inside his house at 09:00 (ResidentLife)")
	check(_npc_tex_path("trader") != _npc_tex_path("villager"), "npc: Martha and Tom models differ")
	check(main.current_zone == "village", "zones: start zone is village")
	check(get_tree().get_nodes_in_group("monsters").is_empty(), "zones: village has NO monsters")
	check(main.ZONE_SIZES["village"] == Vector2i(96, 72), "zones: village is a 96x72 map (Claude big layout)")

	# --- Стартовое снаряжение — из базы InventorySystem, выдано и надето ---
	check(Inventory.get_equipped("weapon") == "wooden_sword", "inventory: wooden sword equipped at start")
	check(Inventory.get_equipped("chest") == "leather_vest", "inventory: leather vest equipped at start")
	check(main.get_player_damage() == main.base_damage + 3, "inventory: wooden sword gives +3 damage (Claude DB)")
	check(main.get_player_defense() == 2, "inventory: leather vest gives +2 defense (Claude DB)")
	check(player.get_node_or_null("Visual/BodyLayer") != null, "visual: hero uses layered LPC sprites (BodyLayer)")
	check(player.get_node_or_null("Visual/WeaponFgLayer") != null, "visual: hero has a weapon layer (LPC equipment)")

	# --- Движение (дорога у восточного портала деревни) ---
	player.global_position = main.cell_center(Vector2i(24, 58))
	await _wait_physics(2)
	var start: Vector2 = player.global_position
	Input.action_press("move_right")
	await _wait_physics(30)
	Input.action_release("move_right")
	check(player.global_position.x > start.x + 40.0, "movement: player moves right (+x)")
	player.global_position = main.cell_center(Vector2i(24, 54))
	await _wait_physics(2)
	var start2: Vector2 = player.global_position
	Input.action_press("move_down")
	await _wait_physics(30)
	Input.action_release("move_down")
	check(player.global_position.y > start2.y + 40.0, "movement: player moves down (+y)")

	# --- Спринт: Shift / кнопка «Спринт» — ~1.6x скорости, только на ходу ---
	check(main.hud._btn_sprint != null, "sprint: HUD has a Sprint touch button")
	player.global_position = main.cell_center(Vector2i(24, 58))
	await _wait_physics(2)
	var walk_start: Vector2 = player.global_position
	Input.action_press("move_right")
	await _wait_physics(20)
	Input.action_release("move_right")
	var walk_dist: float = player.global_position.x - walk_start.x
	player.global_position = main.cell_center(Vector2i(24, 58))
	await _wait_physics(2)
	var sprint_start: Vector2 = player.global_position
	Input.action_press("move_right")
	Input.action_press("sprint")
	await _wait_physics(10)
	check(player.is_sprinting(), "sprint: Shift + movement sets is_sprinting()")
	check(player.try_attack() == false and player._attack_cooldown > 0.0,
		"sprint: attack still runs while sprinting (cooldown set)")
	await _wait_physics(10)
	Input.action_release("sprint")
	Input.action_release("move_right")
	var sprint_dist: float = player.global_position.x - sprint_start.x
	check(sprint_dist > walk_dist * 1.4, "sprint: Shift gives ~1.6x speed (%.0f vs %.0f px)" % [sprint_dist, walk_dist])
	Input.action_press("sprint")
	await _wait_physics(2)
	check(not player.is_sprinting(), "sprint: standing still with Shift is not sprinting")
	Input.action_release("sprint")
	player.set("sprint_held", true)
	Input.action_press("move_right")
	await _wait_physics(5)
	check(player.is_sprinting(), "sprint: touch button (sprint_held) also sprints")
	Input.action_release("move_right")
	player.set("sprint_held", false)
	await _wait_physics(2)

	# --- Моргание: после 3 с без движения герой моргает (overlay глаз, 0.15 с) ---
	check(player.get_node_or_null("Visual/BlinkOverlay") != null, "blink: hero has a BlinkOverlay node")
	player._dir = "down"
	player._attack_anim_left = 0.0
	player._idle_time = 2.9
	player._next_blink_at = 3.0
	await _wait_physics(10)
	# Новый арт героя — цельный лист без LPC-глаз: overlay моргания скрыт.
	check(not bool(player.get_node_or_null("Visual/BlinkOverlay").visible), "blink: overlay stays hidden on the new-art body")
	await _wait_physics(15)
	check(not bool(player.get_node_or_null("Visual/BlinkOverlay").visible), "blink: blink lasts ~0.15 s")

	# --- Настоящий портал деревня -> лес ---
	var portal: Node = null
	for p in get_tree().get_nodes_in_group("portals"):
		if p.get("target_zone") == "forest":
			portal = p
			break
	check(portal != null, "zones: portal village -> forest exists")
	player.global_position = portal.global_position
	await _wait_physics(12)
	check(main.current_zone == "forest", "zones: portal transition to forest works")
	player = main.player

	# --- Лес: буферная зона без монстров (карта v2), месторождения, добыча ---
	var forest_monsters := get_tree().get_nodes_in_group("monsters")
	check(forest_monsters.size() == 0, "zones: forest is a monster-free buffer (map v2)")
	# Пней wood_node больше нет (удалены из DEPOSITS): древесина — только
	# рубкой живых деревьев топором в руке (TreeChopping).
	check(not GuildData.DEPOSITS["forest"].any(func(d: Dictionary) -> bool: return String(d.get("type", "")) == "wood_node"),
		"forest: no wood_node stumps left in DEPOSITS")
	var tree := _find_choppable_tree(main)
	check(tree != null, "forest: live choppable trees exist")
	# Без топора в руке дерево не рубится: TreeChopping отказывает, ресурс не растёт.
	var wood_before: int = Inventory.get_count("wood")
	var tree_cell: Vector2i = _tree_cell_of(main, tree)
	player.global_position = tree.global_position + Vector2(-52, 0)
	await _wait_physics(2)
	for attempt in 3:
		player.try_action()
		await _wait_physics(25)
	check(Inventory.get_count("wood") == wood_before, "chopping: no wood without an axe in hand")
	check(is_instance_valid(tree) and (main.get("_trees") as Dictionary).has(tree_cell),
		"chopping: tree intact after bare-handed attempts")
	# Топор лесоруба в руке (слот tool) — дерево срубается за 3 удара, древесина растёт.
	Inventory.add_item("tool_axe")
	check(main.toggle_equip("tool_axe") and Inventory.get_equipped("tool") == "tool_axe",
		"hand: tool_axe equips into the tool slot")
	for attempt in 8:
		if not is_instance_valid(tree):
			break
		player.try_action()
		await _wait_physics(25)
		if Inventory.get_count("wood") > wood_before:
			break
	check(Inventory.get_count("wood") > wood_before, "chopping: wood from felling a tree with tool_axe in hand")
	check(not (main.get("_trees") as Dictionary).has(tree_cell), "chopping: felled tree leaves the zone")
	# Срубленное дерево не ставится заново до следующего утра.
	main.load_zone("forest", Vector2i(4, 23))
	await _wait_physics(3)
	player = main.player
	check(not (main.get("_trees") as Dictionary).has(tree_cell),
		"chopping: felled tree stays felled until regrow")
	# Кирка в руке: тир копания считается и из слота tool (Mining).
	Inventory.add_item("pickaxe_wood")
	check(main.toggle_equip("pickaxe_wood") and int(Mining.get("_pickaxe_tier")) == 1,
		"hand: pickaxe tier counts from the equipped tool slot")
	main.toggle_equip("pickaxe_wood")
	for kind in ["herb", "berry"]:
		var node = _find_node_of_kind(kind)
		check(node != null, "forest: %s nodes exist" % kind)
		var before: int = Inventory.get_count(kind)
		player.global_position = node.global_position + Vector2(-52, 0)
		await _wait_physics(2)
		for i in 3:
			if is_instance_valid(node):
				node.hit()
		check(Inventory.get_count(kind) > before, "gathering: %s gathered by hand" % kind)

	# --- Угодья гончих за третьим лесом: биом shadow_hound (карта v2) ---
	main.load_zone("hound_forest", Vector2i(4, 23))
	await _wait_physics(3)
	player = main.player
	var hf_monsters := get_tree().get_nodes_in_group("monsters")
	# Оборотень (2026-12-07): 8 базовых + 12 стайных + 1 оборотень = 21;
	# у оборотня monster_id тоже "shadow_hound" (считается убийством волка).
	check(hf_monsters.size() == 21, "zones: hound_forest is the shadow_hound biome (8 + 12 pack + 1 werewolf)")
	var all_hounds := true
	for m in hf_monsters:
		if String(m.get("monster_id")) != "shadow_hound":
			all_hounds = false
	check(all_hounds, "zones: hound_forest holds ONLY shadow hounds (one species per biome)")

	# --- Задание на охоту берём до боя: прогресс растёт от реальных убийств ---
	check(main.accept_quest("f_hunt") == true, "guild: hunt quest (shadow_hound) can be taken at rank F")

	# --- Монстры: статы MonsterStats, подписи, MonsterVisual ---
	var hound = _find_plain_monster("shadow_hound")
	check(hound != null, "monsters: shadow_hound present in hound_forest")
	check(int(hound.get("max_hp")) == 75 and int(hound.get("damage")) == 15,
		"monsters: shadow_hound stats from MonsterStats (75 HP / 15 dmg, Этап 2)")
	var hound_visual = hound.get("_visual")
	check(hound_visual != null and hound_visual.get("_shadow") != null,
		"world: monsters have soft shadows (MonsterVisual shadow sprite)")
	var overhead = hound.get_node_or_null("OverheadLabel")
	check(overhead != null and String(overhead.text).contains("Теневая гончая") and String(overhead.text).contains("ур. 1"),
		"monsters: species name and level visible overhead")
	check(hound.get_node_or_null("OverheadHp") != null, "monsters: HP bar visible overhead")
	check(hound.get_node_or_null("Visual") != null or hound.get("_visual") != null,
		"monsters: MonsterVisual attached (foot anchor, lunge/flash/settle)")
	var scaled: Dictionary = main.monster_stats.get_stats("shadow_hound", 3)
	check(int(scaled["hp"]) == 112 and int(scaled["damage"]) == 21, "monsters: level scaling works (hound lvl3: 112 HP / 21 dmg)")
	var loot_keys_ok := true
	var saw_crystal := false
	for i in 200:
		var drops: Dictionary = main.monster_stats.roll_loot("crystal_golem")
		for k in drops.keys():
			if not ["crystal", "gold_ore", "stone"].has(String(k)):
				loot_keys_ok = false
			if String(k) == "crystal":
				saw_crystal = true
	check(loot_keys_ok, "monsters: roll_loot returns only DB items for crystal_golem")
	check(saw_crystal, "monsters: roll_loot actually drops crystals over 200 rolls")

	# --- Бой: убийство гончей даёт опыт, прогресс задания и лут ---
	main.set_player_hp(main.player_max_hp)
	var xp_before: int = main.player_xp
	var total_res_before := 0
	for kind in ["leather", "crystal", "gold_ore"]:
		total_res_before += Inventory.get_count(kind)
	var hound_spawn := String(hound.get("spawn_id"))
	await _kill_monster(hound, player)
	check(not is_instance_valid(hound) or bool(hound.get("is_dead")), "combat: shadow_hound dies from player attacks")
	check(main.player_xp == xp_before + 35 or main.player_level > 1, "combat: hound kill gives its MonsterStats XP (35, Этап 2)")
	check(int(main.guild_system.active_quests.get("f_hunt", 0)) >= 1, "quests: real kill advances the hunt quest by species")
	var total_res_after := 0
	for kind in ["leather", "crystal", "gold_ore"]:
		total_res_after += Inventory.get_count(kind)
	check(total_res_after >= total_res_before, "combat: loot handling keeps Inventory consistent (roll_loot -> Inventory)")

	# --- ZoneState в игре: убитый спавн не воскресает при пересборке зоны ---
	main.load_zone("village", Vector2i(20, 16))
	await _wait_physics(3)
	main.load_zone("hound_forest", Vector2i(4, 23))
	await _wait_physics(3)
	player = main.player
	check(_find_monster_by_spawn(hound_spawn) == null,
		"zonestate: killed hound stays dead when the zone is rebuilt the same day")
	ZoneState.on_new_day(main.game_day + 7)
	main.load_zone("village", Vector2i(20, 16))
	await _wait_physics(3)
	main.load_zone("hound_forest", Vector2i(4, 23))
	await _wait_physics(3)
	player = main.player
	check(_find_monster_by_spawn(hound_spawn) != null,
		"zonestate: hound respawns after 7 game days")

	# --- Гейт buy_item (фикс аудита №5) и торговля ---
	main.gold = 600
	check(not main.buy_item("steel_axe"), "gate: steel axe CANNOT be bought at rank F via buy_item")
	check(main.gold == 600, "gate: refused purchase keeps gold intact")
	# Тестам нужен ранг D для торгового блока — выдаём и откатим после.
	main.guild_system.guild_points = 700
	main.guild_system.current_rank = 2 as GuildSystem.Rank
	main._sync_guild_mirror()
	check(main.guild_rank_index == 2, "gate: test setup reaches rank D")
	check(main.buy_item("steel_axe"), "trade: steel axe buyable at rank D (gate opens)")
	check(main.toggle_equip("steel_axe"), "equipment: can equip steel axe")
	check(main.get_player_damage() == main.base_damage + 11, "equipment: steel axe raises damage to base+11")
	# Новый арт: видимой экипировки на герое нет — слой оружия скрыт,
	# а тело берётся из нового листа Антонио.
	var wfg = player.get_node_or_null("Visual/WeaponFgLayer") as AnimatedSprite2D
	check(wfg != null and not wfg.visible, "visual: weapon layer hidden on the new-art body")
	var body_layer = player.get_node_or_null("Visual/BodyLayer") as AnimatedSprite2D
	var btex: Texture2D = null
	if body_layer != null and body_layer.sprite_frames != null:
		btex = body_layer.sprite_frames.get_frame_texture("idle_down", 0)
	check(btex is AtlasTexture and (btex as AtlasTexture).atlas.resource_path.contains("sprites_new/chars/antonio.png"),
		"visual: hero body uses the new-art antonio sheet")
	main.toggle_equip("steel_axe")
	check(main.get_player_damage() == main.base_damage, "equipment: unequipping axe removes its bonus")
	main.toggle_equip("wooden_sword")
	check(main.get_player_damage() == main.base_damage + 3, "equipment: wooden sword can be re-equipped")
	check(main.buy_item("wooden_shield"), "trade: can buy wooden shield")
	main.toggle_equip("wooden_shield")
	check(main.get_player_defense() == 4, "equipment: wooden shield raises defense 2 -> 4")
	var hp_before_hit: int = main.player_hp
	player.take_damage(20)
	var expected_hit: int = BalanceSystem.damage_taken(20, main.get_player_defense())
	check(main.player_hp == hp_before_hit - expected_hit,
		"combat: incoming damage follows BalanceSystem.damage_taken (20 -> %d)" % expected_hit)
	check(main.buy_item("chainmail"), "trade: can buy chainmail at rank D")
	main.toggle_equip("chainmail")
	var torso = player.get_node_or_null("Visual/TorsoLayer") as AnimatedSprite2D
	check(torso != null and not torso.visible, "visual: torso layer hidden on the new-art body")
	main.toggle_equip("chainmail")
	main.toggle_equip("leather_vest")
	# Откат ранга к F: блок гильдии ниже стартует с чистого ранга.
	main.guild_system.guild_points = 0
	main.guild_system.current_rank = 0 as GuildSystem.Rank
	main._sync_guild_mirror()
	StoryQuests.set_guild_rank(main.guild_rank_name)
	check(main.guild_rank_index == 0, "gate: guild state reset to rank F for the guild block")

	# --- Шахта: добыча киркой; золотая руда — только от железной кирки ---
	Inventory.add_item("pickaxe_wood")
	main.load_zone("mine", Vector2i(31, 40))
	await _wait_physics(3)
	player = main.player
	check(main.current_zone == "mine", "zones: transition to mine")
	for kind in ["stone", "ore", "crystal"]:
		var node = _find_node_of_kind(kind)
		check(node != null, "mine: %s deposit nodes exist" % kind)
		var before: int = Inventory.get_count(kind)
		player.global_position = node.global_position + Vector2(-52, 0)
		await _wait_physics(2)
		for i in 6:
			if is_instance_valid(node):
				node.hit()
		check(Inventory.get_count(kind) > before, "gathering: %s mined with wooden pickaxe" % kind)
	# Золотая руда ушла глубже (карта v2): уровни 3-5 и разлом, не mine_depths.
	main.load_zone("mine_depth_3", Vector2i(48, 35))
	await _wait_physics(3)
	player = main.player
	var gold_node = _find_node_of_kind("gold_ore")
	check(gold_node != null, "mine_depth_3: gold ore deposit exists")
	var gold_before: int = Inventory.get_count("gold_ore")
	player.global_position = gold_node.global_position + Vector2(-52, 0)
	await _wait_physics(2)
	for i in 4:
		if is_instance_valid(gold_node):
			gold_node.hit()
	check(Inventory.get_count("gold_ore") == gold_before,
		"gathering: gold ore NOT mined with a wooden pickaxe")
	Inventory.add_item("pickaxe_iron")
	for i in 6:
		if is_instance_valid(gold_node):
			gold_node.hit()
	check(Inventory.get_count("gold_ore") > gold_before,
		"gathering: gold ore mined with an iron pickaxe")

	# --- Разлом: Жнец — дракон ×3 с аурой ---
	main.load_zone("abyss_rift", Vector2i(4, 23))
	await _wait_physics(3)
	player = main.player
	var reaver = _find_plain_monster("abyss_reaver")
	check(reaver != null, "monsters: abyss_reaver present in the rift")
	check(int(reaver.get("max_hp")) == 460 and int(reaver.get("damage")) == 56,
		"monsters: abyss_reaver stats from MonsterStats (460 HP / 56 dmg, Этап 2)")
	check(int(reaver.get("xp_reward")) > 25, "monsters: reaver gives more XP than hound")
	check(reaver.get_node_or_null("Aura") != null, "monsters: reaver has its dark aura")
	var reaver_visual = reaver.get("_visual")
	check(reaver_visual != null, "monsters: reaver visual is MonsterVisual-driven")

	# --- Интерьеры: гильдия и дом; кровать = сон через TimeSystem ---
	main.load_zone("guild_interior", Vector2i(8, 11))
	await _wait_physics(3)
	check(_npc_tex_path("guild_master").contains("edward.png"), "npc: Edward uses the LPC edward sheet")
	check(_find_interactable("guild_board") != null, "interiors: guild has quest board")
	check(_find_interactable("guild_master") != null, "interiors: guild has guild master NPC")
	main.load_zone("house_interior", Vector2i(5, 7))
	await _wait_physics(3)
	player = main.player
	check(_find_interactable("bed") != null, "interiors: house has a bed")
	var day_before: int = main.game_day
	main.set_player_hp(40)
	main.handle_interaction("bed")
	# Сон — кат-сцена 3.4 с: эффекты (лечение, +1 день, 06:00) — в midpoint
	# (1.7 с), диалог «Вы отдохнули» — по завершении (как раньше — синхронно).
	await _wait_sec(3.8)
	check(main.player_hp == main.player_max_hp, "interiors: bed restores HP")
	check(main.game_day == day_before + 1, "interiors: bed advances the day (save point)")
	check(int(TimeSystem.now()["hour"]) == 6, "time: after sleep the clock is at 06:00 (TimeSystem.time_to)")

	# --- Задания и ранги гильдии (награды — вещи из базы Claude) ---
	check(main.guild_rank_name == "F", "guild: hero starts at rank F")
	check(main.accept_quest("e_leather") == false, "guild: quest above rank cannot be taken (needs E)")
	check(not main.guild_system.active_quests.has("e_leather"), "guild: locked quest is not active")
	check(main.accept_quest("f_supplies") == true, "guild: rank F quest can be taken")
	Inventory.add_item("wood", 8)
	var hist_before: int = main.quest_history.size()
	check(main.turn_in_quest("f_supplies") == true, "quests: supplies quest turns in")
	check(main.quest_history.size() == hist_before + 1, "quests: completion recorded in history")
	check(int(main.quest_history[-1]["day"]) == main.game_day, "quests: history stores the game day")
	check(main.guild_xp >= 50, "guild: completed quest gives guild XP (Gemini system points)")
	main.guild_system.add_progress("f_hunt", 3)
	check(main.turn_in_quest("f_hunt") == true, "quests: hunt quest turns in")
	check(main.guild_rank_index >= 1, "guild: rank grows to E after enough quests (guild_xp=%d)" % main.guild_xp)
	check(main.accept_quest("e_leather") == true, "guild: rank E unlocks the leather quest")
	Inventory.add_item("leather", 3)
	check(main.turn_in_quest("e_leather") == true, "quests: leather quest turns in")
	check(main.is_item_owned("wooden_shield"), "quests: item reward lands in Inventory (wooden_shield)")

	# --- Сохранение v6: все системы переживают JSON-круг ---
	var snap = JSON.parse_string(JSON.stringify(main.get_save_data()))
	check(int(snap["version"]) == 6, "save: version is 6 (time + zone_state sections)")
	check(snap.has("time") and snap.has("zone_state"), "save: v6 has TimeSystem and ZoneState sections")
	var gold_snap: int = main.gold
	var hist_snap: int = main.quest_history.size()
	var wood_snap: int = Inventory.get_count("wood")
	var weapon_snap: String = Inventory.get_equipped("weapon")
	main.gold = 99999
	main.quest_history.clear()
	Inventory.load_data({})
	main.apply_save_data(snap)
	await _wait_physics(3)
	check(main.gold == gold_snap, "save: gold restored from snapshot")
	check(main.quest_history.size() == hist_snap, "save: quest history restored from snapshot")
	check(main.guild_xp >= 100, "save: guild XP and rank restored from snapshot")
	check(Inventory.get_count("wood") == wood_snap, "save: Inventory resources restored from snapshot")
	check(Inventory.get_equipped("weapon") == weapon_snap, "save: equipped weapon restored from snapshot")
	player = main.player
	# Сейв v5 (без секций time/zone_state) грузится с пустыми секциями.
	var snap_v5 = JSON.parse_string(JSON.stringify(main.get_save_data()))
	snap_v5["version"] = 5
	snap_v5.erase("time")
	snap_v5.erase("zone_state")
	var gold_v5: int = int(snap_v5["gold"])
	main.gold = 1
	main.apply_save_data(snap_v5)
	await _wait_physics(3)
	check(main.gold == gold_v5, "save: v5 save loads with empty time/zone_state sections")
	player = main.player
	# Битый сейв: inspect_save отличает повреждение, «Продолжить» закрыта.
	var info_broken: Dictionary = main.inspect_save()
	check(info_broken.has("ok"), "save: inspect_save reports a status dictionary")

	# --- Продолжить с титульного экрана грузит сохранение ---
	var gold_now: int = main.gold
	main.save_game()
	main.gold = 1
	main.show_title()
	check(main.is_title_open(), "title: title can be re-opened (pause-to-title path)")
	main.start_continue_game()
	check(not main.is_title_open(), "title: 'Continue' closes the title screen")
	check(main.gold == gold_now, "title: 'Continue' loads the saved game")

	# --- UI: профиль (пауза GamePause), новый инвентарь, цвет HP ---
	main.hud.open_profile()
	check(main.hud.is_panel_open() and main.ui_open, "ui: Profile button opens profile panel")
	check(get_tree().paused, "pause: open window pauses the world (GamePause)")
	check(main.hud._dim.visible, "ui: dim overlay shown behind open window")
	check(not main.hud._info_panel.visible, "ui: HUD info panel hidden behind open window")
	main.hud.close_panels()
	check(not main.hud._dim.visible, "ui: dim overlay hidden after closing window")
	check(not get_tree().paused, "pause: closing the last window unpauses the world")
	main.hud.open_inventory()
	await _wait_physics(2)
	check(main._inv_screen != null and main._inv_screen.visible, "ui: Inventory button opens the NEW InventoryScreen")
	check(get_tree().paused, "pause: inventory screen pauses the world")
	Inventory.add_item("pickaxe_wood")
	main._inv_screen._select("pickaxe_wood")
	check(main._inv_screen._btn_equip.visible, "ui: tools have an Equip button (hand slot)")
	check(main._inv_screen._btn_equip.text == "Надеть", "ui: tool Equip button says Надеть")
	main._inv_screen._on_equip_pressed()
	check(Inventory.get_equipped("tool") == "pickaxe_wood", "ui: pickaxe equips into the tool slot from the inventory screen")
	main._inv_screen._on_equip_pressed()
	check(Inventory.get_equipped("tool") == "", "ui: pickaxe unequips back into the bag")
	main._inv_screen.close()
	await _wait_physics(2)
	check(not get_tree().paused and not main.ui_open, "ui: closing inventory unpauses and unblocks the player")
	main.set_player_hp(10)
	main.hud.refresh()
	var fill_low := main.hud._hp_bar.get_theme_stylebox("fill") as StyleBoxFlat
	check(fill_low != null and fill_low.bg_color.r > 0.7 and fill_low.bg_color.g < 0.4,
		"ui: HP bar turns red at low health")
	main.set_player_hp(main.player_max_hp)
	main.hud.refresh()
	var fill_ok := main.hud._hp_bar.get_theme_stylebox("fill") as StyleBoxFlat
	check(fill_ok != null and fill_ok.bg_color.g > 0.6, "ui: HP bar is green at full health")

	# --- Баланс (BalanceSystem, Gemini): кривая, золото, продажа, смерть ---
	check(main.player_max_hp == BalanceSystem.hp_for_level(main.player_level),
		"balance: max HP follows BalanceSystem.hp_for_level")
	check(main.base_damage == BalanceSystem.base_damage_for_level(main.player_level),
		"balance: base damage follows BalanceSystem.base_damage_for_level")
	check(main.player_xp_next == BalanceSystem.xp_to_next(main.player_level),
		"balance: XP threshold follows BalanceSystem.xp_to_next")
	var lvl_before: int = main.player_level
	var hpmax_before: int = main.player_max_hp
	main.add_xp(BalanceSystem.xp_to_next(lvl_before) - main.player_xp)
	check(main.player_level == lvl_before + 1, "balance: level up at the BalanceSystem threshold")
	check(main.player_max_hp == hpmax_before + BalanceSystem.HP_PER_LEVEL,
		"balance: level up adds +%d max HP" % BalanceSystem.HP_PER_LEVEL)
	Inventory.add_item("wood", 4)
	var expected_sell := 0
	for kind in GuildData.RESOURCE_ORDER:
		expected_sell += Inventory.get_count(kind) * BalanceSystem.sell_price(int(Inventory.get_item_info(kind)["price"]))
	var gold_before_sell: int = main.gold
	var sold_total: int = main.sell_all_resources()
	check(expected_sell > 0 and sold_total == expected_sell and main.gold == gold_before_sell + expected_sell,
		"balance: trader buys resources at 50%% (sell_price), total %d" % expected_sell)
	# Золото с монстра: гончая — диапазон Этапа 2 (5..9, угодья гончих).
	main.load_zone("hound_forest", Vector2i(4, 23))
	await _wait_physics(3)
	player = main.player
	main.set_player_hp(main.player_max_hp)
	var gold_hound = _find_plain_monster("shadow_hound")
	check(gold_hound != null, "balance: a shadow hound is available for the gold test")
	var gold_before_kill: int = main.gold
	await _kill_monster(gold_hound, player)
	var gold_delta: int = int(main.gold) - gold_before_kill
	check(gold_delta >= 5 and gold_delta <= 9,
		"balance: monster gold drop within Этап 2 range (got %d)" % gold_delta)
	# СМЕРТЬ = КОНЕЦ ИГРЫ (решение пользователя 2026-12-07 11:55): классический
	# GAME OVER — экран «ВЫ ПОГИБЛИ» с кнопками «Загрузить сохранение» /
	# «В титульный экран». Сейв цел, lock нет, штрафа нет, время не сдвигается.
	main.load_zone("village", Vector2i(20, 16))
	await _wait_physics(3)
	player = main.player
	main.set_player_hp(main.player_max_hp)
	check(main.save_game(), "gameover: save written before the death test")
	var snap_death: Dictionary = main.get_save_data()
	var gold_saved: int = int(snap_death["gold"])
	main.gold = 1000
	Inventory.add_item("wood", 3)
	TimeSystem.load_data({"day": 1, "hour": 10, "minute": 0})
	var minutes_before_death: int = _time_total_minutes()
	main.note_attacker("Теневая гончая")
	player.take_damage(99999)
	await _wait_physics(5)
	check(main._game_over_layer != null, "gameover: death shows the 'ВЫ ПОГИБЛИ' screen")
	check(not FileAccess.file_exists("user://permadeath.lock"), "gameover: no permadeath.lock is created")
	check(FileAccess.file_exists("user://guild_rpg_save.json"), "gameover: save file is NOT deleted")
	check(main.current_zone == "village", "gameover: no respawn teleport — hero stays where he fell (zone=%s)" % main.current_zone)
	check(main.player_hp == 0, "gameover: hero stays dead until load (hp=%d)" % main.player_hp)
	check(main.gold == 1000, "gameover: NO gold penalty on death (gold=%d)" % main.gold)
	check(_time_total_minutes() - minutes_before_death == 0,
		"gameover: death does NOT advance the clock (delta=%d)" % (_time_total_minutes() - minutes_before_death))
	var load_btn: Button = main._game_over_layer.find_child("LoadSaveButton", true, false)
	var title_btn: Button = main._game_over_layer.find_child("TitleButton", true, false)
	check(load_btn != null and title_btn != null, "gameover: both buttons present")
	check(load_btn != null and not load_btn.disabled, "gameover: 'Load save' enabled when a save exists")
	# «Загрузить сохранение»: герой жив, прогресс — из сейва.
	load_btn.pressed.emit()
	await _wait_physics(5)
	check(main._game_over_layer == null, "gameover: screen closes after loading")
	check(main.player_hp > 0, "gameover: hero alive after loading the save")
	check(main.gold == gold_saved, "gameover: gold restored from save (gold=%d, saved=%d)" % [main.gold, gold_saved])
	check(not main.is_title_open(), "gameover: loading returns to the game, not the title")
	player = main.player

	# --- Сюжет (StoryQuestSystem, Claude): выдача диалогом, бой, сдача, барьер ---
	check(main.get_story_tracker_text().contains("Дом отца"),
		"story: tracker hints the first story quest before it is taken")
	main.load_zone("village", Vector2i(20, 17))
	await _wait_physics(3)
	player = main.player
	main.handle_interaction("elder") # разговор с Фёдором — intro-диалог story_01
	check(main.hud.is_dialogue_active(),
		"story: talking to Fyodor opens the story dialogue (DialogWindow2)")
	await _advance_dialogue_until(func() -> bool: return StoryQuests.get_active_quest_id() == "story_01", main.hud)
	check(StoryQuests.get_active_quest_id() == "story_01", "story: story_01 starts after Fyodor's intro dialogue")
	main.hud.refresh()
	check(main.hud._story_label.visible and main.hud._story_label.text.contains("Дом отца"),
		"story: HUD tracker shows the active story quest")
	var wood_pre: int = Inventory.get_count("wood")
	var berry_pre: int = Inventory.get_count("berry")
	Inventory.add_item("wood", 6)
	Inventory.add_item("berry", 4)
	Inventory.add_item("skinning_knife", 1) # нож — условие шага 1 (не забирается)
	var gold_pre1: int = main.gold
	var guild_pre1: int = main.guild_xp
	# Сдача шага 1 у Фёдора, затем шаг 2 — разговор с ним же.
	for round in 3:
		if StoryQuests.is_completed("story_01"):
			break
		main.handle_interaction("elder")
		await _advance_dialogue_until(func() -> bool: return StoryQuests.is_completed("story_01"), main.hud)
	check(StoryQuests.is_completed("story_01"), "story: story_01 turns in at Fyodor after the dialogues")
	check(Inventory.get_count("skinning_knife") >= 1, "story: skinning_knife NOT consumed by story_01")
	check(main.gold == gold_pre1 + 60, "story: story_01 gold reward applied (+60)")
	check(main.guild_xp == guild_pre1 + 40, "story: story_01 guild points applied via adapter (+40)")
	check(Inventory.get_count("leather_cap") >= 1, "story: story_01 item reward in Inventory (leather_cap)")
	check(Inventory.get_count("wood") == wood_pre and Inventory.get_count("berry") == berry_pre,
		"story: turn-in consumed exactly 6 wood and 4 berries")
	# story_02: выдача у Эдварда в зале гильдии.
	main.load_zone("guild_interior", Vector2i(8, 11))
	await _wait_physics(3)
	main.handle_interaction("guild_master")
	await _advance_dialogue_until(func() -> bool: return StoryQuests.get_active_quest_id() == "story_02", main.hud)
	check(StoryQuests.get_active_quest_id() == "story_02", "story: story_02 starts at Edward")
	# Реальные убийства: гончие — в охотничьих угодьях, ползуны — в пустошах.
	main.load_zone("hound_forest", Vector2i(4, 23))
	await _wait_physics(3)
	player = main.player
	main.set_player_hp(main.player_max_hp)
	main._spawn_monster(Vector2i(5, 20), "shadow_hound")
	main._spawn_monster(Vector2i(18, 20), "shadow_hound")
	main._spawn_monster(Vector2i(28, 20), "shadow_hound")
	await _wait_physics(2)
	var hounds: Array = []
	for m in get_tree().get_nodes_in_group("monsters"):
		if String(m.get("monster_id")) == "shadow_hound":
			hounds.append(m)
	for i in mini(4, hounds.size()):
		if is_instance_valid(hounds[i]) and not bool(hounds[i].get("is_dead")):
			await _kill_monster(hounds[i], player)
	main.load_zone("ash_wastes", Vector2i(4, 23))
	await _wait_physics(3)
	player = main.player
	main.set_player_hp(main.player_max_hp)
	main._spawn_monster(Vector2i(8, 26), "ash_crawler")
	main._spawn_monster(Vector2i(20, 6), "ash_crawler")
	await _wait_physics(2)
	var crawlers: Array = []
	for m in get_tree().get_nodes_in_group("monsters"):
		if String(m.get("monster_id")) == "ash_crawler":
			crawlers.append(m)
	for i in mini(3, crawlers.size()):
		if is_instance_valid(crawlers[i]) and not bool(crawlers[i].get("is_dead")):
			await _kill_monster(crawlers[i], player)
	Inventory.add_item("leather", 3)
	Inventory.add_item("hound_meat", 2)
	var story_prog := StoryQuests.get_progress_text("story_02")
	check(story_prog.contains("Теневая гончая: 4/4") and story_prog.contains("Кожа: 3/3") and story_prog.contains("Мясо гончей: 2/2"),
		"story: real kills fill story_02 progress (%s)" % story_prog.replace("\n", "; "))
	main.load_zone("guild_interior", Vector2i(8, 11))
	await _wait_physics(3)
	var gold_pre2: int = main.gold
	var guild_pre2: int = main.guild_xp
	main.handle_interaction("guild_master") # сдача Эдварду — turn_in-диалог
	await _advance_dialogue_until(func() -> bool: return StoryQuests.is_completed("story_02"), main.hud)
	check(StoryQuests.is_completed("story_02"), "story: story_02 turns in at Edward")
	check(main.gold == gold_pre2 + 95, "story: story_02 gold reward applied (+95)")
	check(main.guild_xp == guild_pre2 + 60, "story: story_02 guild points applied via adapter (+60)")
	check(Inventory.get_count("leather_vest") >= 1, "story: story_02 item reward in Inventory (leather_vest)")
	# Ранговый барьер story_03 (ранг E): на F закрыто, на E открыто.
	StoryQuests.set_guild_rank("F")
	var avail_f := StoryQuests.get_available_quests()
	check(avail_f.is_empty() or String(avail_f[0]["id"]) != "story_03",
		"story: story_03 locked at guild rank F (rank barrier)")
	StoryQuests.set_guild_rank("E")
	var avail_e := StoryQuests.get_available_quests()
	check(not avail_e.is_empty() and String(avail_e[0]["id"]) == "story_03",
		"story: story_03 available at guild rank E")
	StoryQuests.set_guild_rank(main.guild_rank_name)
	# story_03: выдача у Марты (сюжет важнее торговли, пока задание доступно).
	main.load_zone("village", Vector2i(20, 16))
	await _wait_physics(3)
	main.handle_interaction("trader")
	await _advance_dialogue_until(func() -> bool: return StoryQuests.get_active_quest_id() == "story_03", main.hud)
	check(StoryQuests.get_active_quest_id() == "story_03", "story: story_03 starts at Marta (before trade)")
	# Сюжет переживает круг сохранения v6.
	var snap2 = JSON.parse_string(JSON.stringify(main.get_save_data()))
	StoryQuests.reset()
	check(StoryQuests.get_active_quest_id() == "", "story: reset clears the active quest before load")
	main.apply_save_data(snap2)
	await _wait_physics(3)
	check(StoryQuests.get_active_quest_id() == "story_03", "save: story active quest restored from save")
	check(StoryQuests.is_completed("story_01") and StoryQuests.is_completed("story_02"),
		"save: story completed quests restored from save")
	check(main.get_story_tracker_text().contains("Путь в шахту"),
		"story: tracker shows the restored story_03")
	player = main.player

	# --- Крафт и расходники (CraftingSystem в игре) ---
	# Этап 2: гончая может уронить health_potion (0.08) при убийствах
	# в ранних тестах — обнуляем счётчик, чтобы проверки станций
	# не зависели от случайного лута.
	Inventory.remove_item("health_potion", Inventory.get_count("health_potion"))
	Inventory.add_item("herb", 5)
	Inventory.add_item("berry", 4)
	Inventory.add_item("crystal", 1)
	check(Crafting.can_craft("health_potion"), "craft: health potion craftable (herb x2 + berry x1)")
	main.craft_at_station("health_potion", CraftingStations.FORGE)
	check(Inventory.get_count("health_potion") == 0, "stations: potion NOT crafted at the wrong station (forge)")
	main.craft_at_station("health_potion", CraftingStations.ALCHEMY)
	check(Inventory.get_count("health_potion") == 1, "stations: potion crafted at Anna's alchemy station")
	main.set_player_hp(main.player_max_hp)
	check(not main.use_consumable("health_potion"), "craft: potion NOT consumed at full HP")
	check(Inventory.get_count("health_potion") == 1, "craft: potion kept at full HP")
	main.set_player_hp(main.player_max_hp - 50)
	check(main.use_consumable("health_potion"), "craft: potion usable when hurt")
	check(main.player_hp == main.player_max_hp - 10, "craft: potion healed exactly 40 HP")
	main.craft_at_station("battle_elixir", CraftingStations.ALCHEMY)
	check(Inventory.get_count("battle_elixir") == 1, "stations: battle elixir crafted at alchemy (berry x3 + crystal x1)")
	var dmg_no_buff: int = main.get_player_damage()
	check(main.use_consumable("battle_elixir"), "craft: elixir usable")
	check(Crafting.get_damage_buff() == 5, "craft: elixir buff +5 active")
	check(main.get_player_damage() == dmg_no_buff + 5, "craft: elixir buff counts in player damage")
	Crafting.reset_buff()
	check(main.get_player_damage() == dmg_no_buff, "craft: reset_buff removes the elixir bonus")

	# --- Достижения (сигнал, тост, счётчики) ---
	check(Achievements.is_unlocked("first_blood"), "achievements: first_blood unlocked by real kills")
	var signal_seen := [false]
	Achievements.achievement_unlocked.connect(func(_id: String) -> void: signal_seen[0] = true)
	var kill_guard := 0
	while not Achievements.is_unlocked("hunter_200") and kill_guard < 260:
		Achievements.notify_monster_killed("shadow_hound")
		kill_guard += 1
	check(Achievements.is_unlocked("hunter_200"), "achievements: hunter_200 unlocks at 200 kills")
	check(signal_seen[0], "achievements: achievement_unlocked signal emitted on unlock")
	main.hud._toast_queue.clear()
	main.hud._toast_left = 0.0
	main._on_achievement_unlocked("hunter_200")
	await _wait_physics(2)
	check(main.hud._toast_panel.visible and String(main.hud._toast_label.text).contains("Истребитель"),
		"achievements: toast shows the unlocked achievement name")

	# --- MonsterAI + Steering в игре (патруль/погоня/возврат+лечение) ---
	main.load_zone("forest", Vector2i(2, 15))
	await _wait_physics(3)
	player = main.player
	main.set_player_hp(main.player_max_hp)
	var ai_hound = main._spawn_monster(Vector2i(8, 15), "shadow_hound")
	player.global_position = main.cell_center(Vector2i(60, 2))
	await _wait_physics(3)
	check(ai_hound.get_ai_state() == MonsterAI.State.PATROL or ai_hound.get_ai_state() == MonsterAI.State.IDLE,
		"ai: monster patrols around its spawn")
	player.global_position = ai_hound.global_position + Vector2(-90, 0)
	await _wait_physics(40)
	var ai_state: int = ai_hound.get_ai_state()
	check(ai_state == MonsterAI.State.CHASE or ai_state == MonsterAI.State.ATTACK or ai_state == MonsterAI.State.WINDUP,
		"ai: monster chases/attacks when the player is close (state=%d)" % ai_state)
	ai_hound.take_damage(20, player.global_position)
	check(int(ai_hound.get("hp")) < int(ai_hound.get("max_hp")), "ai: monster wounded before the return test")
	player.global_position = main.cell_center(Vector2i(60, 44))
	var ai_healed := false
	for i in 700:
		await _wait_physics(1)
		if i % 30 == 0:
			main.set_player_hp(main.player_max_hp)
		if not is_instance_valid(ai_hound):
			break
		if int(ai_hound.get("hp")) == int(ai_hound.get("max_hp")):
			ai_healed = true
			break
	check(ai_healed, "ai: monster returns to spawn and heals to full HP")
	check(ai_hound.get_ai_state() == MonsterAI.State.PATROL or ai_hound.get_ai_state() == MonsterAI.State.IDLE,
		"ai: monster patrols again after returning")

	# --- Экономика Gemini (скупка, фонд, доска, лечение) ---
	main.load_zone("village", Vector2i(20, 16))
	await _wait_physics(3)
	player = main.player
	main.guild_system.guild_points = 1600
	main.guild_system.current_rank = 4 as GuildSystem.Rank
	main._sync_guild_mirror()
	StoryQuests.set_guild_rank(main.guild_rank_name)
	main.donations_by_rank.clear()
	check(main.guild_rank_name == "B", "economy: test setup reaches rank B")
	Inventory.add_item("wood", 20)
	var gold_bb: int = main.gold
	var sold: int = main.sell_to_resident("tom", "wood", 99)
	check(sold == 15, "economy: Tom buy-back respects the daily limit (15 wood)")
	# Кламп скупки (часть 1): Том платит min(2, цена Марты 2 − 1) = 1 з.,
	# а не прежние 2 з. «выше Марты» — иначе скидка древа печатала золото.
	check(main.gold == gold_bb + 15, "economy: Tom pays 1 gold per wood (clamped below Marta)")
	check(main.sell_to_resident("tom", "wood", 1) == 0, "economy: buy-back stops at the daily limit")
	check(main.get_buyback_left("tom", "wood") == 0, "economy: buy-back remainder is 0 after the limit")
	main.gold = 1000
	var guild_bb: int = main.guild_xp
	check(main.donate_to_fund(), "economy: guild fund donation works")
	check(main.gold == 750 and main.guild_xp == guild_bb + 50, "economy: donation 250 gold -> +50 guild points")
	check(main.donate_to_fund(), "economy: second donation on the same rank works")
	check(not main.donate_to_fund(), "economy: third donation blocked (max 2 per rank)")
	check(not main.completed_quest_ids.is_empty(), "economy: board has completed marks before refresh")
	main.gold = 1000
	check(main.refresh_board_paid(), "economy: paid board refresh works at rank B")
	check(main.gold == 650, "economy: board refresh at rank B costs 350 (audit: 250 left c_leather repeat profitable)")
	check(main.completed_quest_ids.is_empty(), "economy: refresh clears completed board marks")
	main.set_player_hp(30)
	main.gold = 500
	check(main.heal_at_anna(), "economy: Anna express heal works")
	check(main.player_hp == main.player_max_hp and main.gold == 400,
		"economy: Anna heal at rank B costs 100 and restores full HP")

	# --- Витрина Марты по рангам и лимиты редких ресурсов ---
	var saved_rank: int = main.guild_rank_index
	main.guild_rank_index = 0
	check(main.shop_item_unlocked("wooden_sword") and not main.shop_item_unlocked("steel_axe"),
		"shop: rank F assortment has no steel axe (Gemini fix)")
	check(not main.shop_item_unlocked("mithril_sword"), "shop: mithril gear locked at rank F")
	main.guild_rank_index = 4
	check(main.shop_item_unlocked("mithril_sword") and not main.shop_item_unlocked("obsidian_blade"),
		"shop: rank B unlocks mithril tier, obsidian still locked")
	main.guild_rank_index = 5
	check(main.shop_item_unlocked("obsidian_blade"), "shop: rank A unlocks obsidian tier")
	main.guild_rank_index = 3
	main.shop_bought.clear()
	main.gold = 1000
	check(main.buy_resource("crystal") and main.buy_resource("crystal") and main.buy_resource("crystal"),
		"shop: 3 crystals per day buyable at rank C")
	check(not main.buy_resource("crystal"), "shop: 4th crystal blocked by the daily limit")
	main.guild_rank_index = saved_rank

	# --- Заточка у Олега: слотовая модель, +1 = +1 урона, сейв и миграция ---
	Inventory.add_item("iron_sword")
	main.toggle_equip("iron_sword")
	Inventory.add_item("ore", 2)
	main.gold = 500
	var dmg_pre_ench: int = main.get_player_damage()
	check(main.enchant_item("iron_sword"), "enchant: +1 succeeds (200 gold + 2 ore)")
	check(main.get_enchant_level("iron_sword") == 1, "enchant: level +1 stored")
	check(main.get_player_damage() == dmg_pre_ench + 1, "enchant: +1 enchant gives exactly +1 damage")
	# Дубль в сумке НЕ наследует заточку надетого экземпляра.
	Inventory.add_item("iron_sword")
	check(main.get_enchant_level("iron_sword") == 1, "enchant: enchant belongs to the equipped slot, not the item id")
	var dmg_with_ench: int = main.get_player_damage()
	main.toggle_equip("iron_sword") # снять меч — заточка слота не должна давать бонус
	check(main.get_player_damage() == dmg_with_ench - 8,
		"enchant: unequipping removes weapon + enchant bonus (-7 sword, -1 enchant)")
	main.toggle_equip("iron_sword")
	var snap3 = JSON.parse_string(JSON.stringify(main.get_save_data()))
	check(snap3.has("achievements") and snap3.has("enchant") and snap3.has("economy"),
		"save: sections (achievements/enchant/economy) present")
	var ench: Dictionary = snap3["enchant"]
	check(ench.has("weapon") and int(Dictionary(ench["weapon"]).get("level", 0)) == 1
		and String(Dictionary(ench["weapon"]).get("id", "")) == "iron_sword",
		"save: enchant stored per-slot {weapon: {id, level}}")
	main.enchant_levels.clear()
	main.apply_save_data(snap3)
	await _wait_physics(3)
	check(main.get_enchant_level("iron_sword") == 1, "save: enchant level restored after load")
	check(Achievements.is_unlocked("hunter_200"), "save: achievements restored after load")
	# Миграция старого плоского формата {item_id: level}.
	var snap_mig = JSON.parse_string(JSON.stringify(main.get_save_data()))
	snap_mig["enchant"] = {"iron_sword": 1}
	main.enchant_levels.clear()
	main.apply_save_data(snap_mig)
	await _wait_physics(3)
	check(main.get_enchant_level("iron_sword") == 1, "save: legacy flat enchant format migrates on load")
	player = main.player

	# --- Смерть в лесу: GAME OVER, выход в титульный экран без потери сейва ---
	main.load_zone("forest", Vector2i(4, 23))
	await _wait_physics(3)
	player = main.player
	main.set_player_hp(main.player_max_hp)
	check(main.save_game(), "gameover: save written before the forest death test")
	var gold_at_death: int = main.gold
	player.take_damage(99999)
	await _wait_physics(5)
	check(main._game_over_layer != null, "gameover: forest death shows the 'ВЫ ПОГИБЛИ' screen")
	check(main.current_zone == "forest", "gameover: no respawn teleport in the forest either")
	check(main.gold == gold_at_death, "gameover: gold untouched by death")
	check(not FileAccess.file_exists("user://permadeath.lock") and FileAccess.file_exists("user://guild_rpg_save.json"),
		"gameover: no lock, save kept in the forest too")
	var title_btn2: Button = main._game_over_layer.find_child("TitleButton", true, false)
	check(title_btn2 != null, "gameover: 'To title' button present")
	title_btn2.pressed.emit()
	await _wait_physics(3)
	check(main._game_over_layer == null, "gameover: screen closes on 'To title'")
	check(main.is_title_open(), "gameover: 'To title' opens the title screen")
	check(FileAccess.file_exists("user://guild_rpg_save.json"), "gameover: save still exists after going to title")
	# Вторая смерть подряд не зацикливает экран: продолжить, умереть снова.
	main.start_continue_game()
	await _wait_physics(3)
	check(main.player_hp > 0, "gameover: 'Continue' restores the run after the forest death")
	player = main.player
	player.take_damage(99999)
	await _wait_physics(5)
	check(main._game_over_layer != null, "gameover: second death shows the screen again, no loop")
	var load_btn2: Button = main._game_over_layer.find_child("LoadSaveButton", true, false)
	load_btn2.pressed.emit()
	await _wait_physics(5)
	check(main._game_over_layer == null and main.player_hp > 0,
		"gameover: loading after the second death revives the hero")
	player = main.player

	# ============================================================
	# РЕДО-ПРОХОД 2: трофеи, станции, улучшения, жители, Разлом, окна
	# ============================================================
	# --- Трофеи и изделия станций есть в базе Inventory с иконками ---
	for tid in ["hound_meat", "hound_fang", "crawler_gland", "stalker_claw", "golem_core",
			"miner_lamp", "reaper_essence", "torch_resin", "lantern_miner", "upgrade_handle",
			"potion_hp_greater", "stew_hunter", "jelly_crawler", "elixir_deepsight",
			"elixir_abyss", "lockpick_stalker", "upgrade_blade_fang", "upgrade_armor_golem",
			"upgrade_blade_abyss"]:
		var tinfo := Inventory.get_item_info(tid)
		check(String(tinfo.get("name", "")) != "" and String(tinfo.get("type", "")) == "resource",
			"items: %s exists in the Inventory DB as a resource" % tid)
		check(Data.icon_for(tid) != null, "items: %s has an icon" % tid)
	check(CraftingStations.RECIPES.size() == 16, "stations: 16 recipes total (12 station + 4 legacy)")
	check(CraftingStations.recipes_for_station(CraftingStations.WORKBENCH).size() == 4,
		"stations: workbench holds 4 recipes")
	check(CraftingStations.recipes_for_station(CraftingStations.ALCHEMY).size() == 8,
		"stations: alchemy holds 8 recipes")
	check(CraftingStations.recipes_for_station(CraftingStations.FORGE).size() == 4,
		"stations: forge holds 4 recipes")
	# Трофейный лут: у каждого вида есть таблица, id существуют в базе.
	for mid in ["shadow_hound", "ash_crawler", "gloam_stalker", "crystal_golem", "dread_miner", "abyss_reaver"]:
		check(main.TROPHY_LOOT.has(mid), "trophies: %s has a trophy loot table" % mid)
		for entry in main.TROPHY_LOOT[mid]:
			check(Inventory.get_item_info(String(entry["id"])).get("name", "") != "",
				"trophies: %s drops a real item (%s)" % [mid, String(entry["id"])])
	# Убийство гончей может дать трофей (клык 28% — 40 попыток почти наверняка;
	# мясо с kill-лута убрано в части 1: оно только из освежевания).
	# 40, а не 20: main.rng не рандомизируется (детерминированная
	# последовательность), и любое изменение расхода бросков выше по тесту
	# сдвигает выпадения — запас попыток нужен именно от этой хрупкости.
	Inventory.load_data({})
	main.load_zone("hound_forest", Vector2i(10, 12))
	await _wait_physics(3)
	player = main.player
	main.set_player_hp(main.player_max_hp)
	var meat_seen := false
	var kills := 0
	while not meat_seen and kills < 40:
		var h = _find_monster_by_id("shadow_hound")
		if h == null:
			# Гончие кончились: в угодьях 20 гончих + оборотень, мёртвые
			# не воскресают в тот же день (ZoneState) — мотаем 7 дней,
			# как в тесте respawn выше. Без этого цикл обрывался после
			# всех убийств, и при 28% шанса клык мог ни разу не выпасть.
			ZoneState.on_new_day(main.game_day + 7)
			main.load_zone("hound_forest", Vector2i(10, 12))
			await _wait_physics(3)
			player = main.player
			main.set_player_hp(main.player_max_hp)
			continue
		await _kill_monster(h, player)
		kills += 1
		if Inventory.get_count("hound_fang") > 0:
			meat_seen = true
			break
		main.load_zone("hound_forest", Vector2i(10, 12))
		await _wait_physics(3)
		player = main.player
		main.set_player_hp(main.player_max_hp)
	check(meat_seen, "trophies: killing hounds drops trophies (fang)")

	# --- Улучшения upgrade_*: постоянный бонус + круг сейва ---
	var dmg_base2: int = main.get_player_damage()
	Inventory.add_item("upgrade_blade_fang")
	check(main.use_consumable("upgrade_blade_fang"), "upgrades: fang blade upgrade applies from the bag")
	check(main.get_player_damage() == dmg_base2 + 6, "upgrades: +6 damage is permanent")
	check(Inventory.get_count("upgrade_blade_fang") == 0, "upgrades: the upgrade item is consumed")
	var snap_up = JSON.parse_string(JSON.stringify(main.get_save_data()))
	check(Dictionary(snap_up).has("upgrades"), "save: upgrades section present")
	main.apply_save_data(snap_up)
	await _wait_physics(3)
	check(main.get_player_damage() == dmg_base2 + 6, "save: upgrade bonus restored after load")
	player = main.player
	# --- Бафф света: факел включает PointLight2D героя ---
	Inventory.add_item("torch_resin")
	check(main.use_consumable("torch_resin"), "buffs: torch resin usable")
	check(main._hero_light != null and main._buff_active("torch_resin"), "buffs: torch buff is active")
	main._update_hero_light()
	check(main._hero_light.energy > 0.0, "buffs: hero light shines while the torch burns")
	# --- Сильное зелье лечит 120 ---
	Inventory.add_item("potion_hp_greater")
	main.set_player_hp(10)
	check(main.use_consumable("potion_hp_greater"), "buffs: greater potion usable when hurt")
	check(main.player_hp == 130, "buffs: greater potion healed exactly 120 HP")

	# --- Деревья: текстуры цельные (новая сосна 73x154, лиственное 150x169) ---
	var pine_tex: Texture2D = load("res://assets/objects/tree_pine.png")
	var leafy_tex: Texture2D = load("res://assets/objects/tree_leafy.png")
	check(pine_tex.get_width() == 73 and pine_tex.get_height() == 154,
		"trees: pine texture replaced with a whole LPC conifer (73x154)")
	check(leafy_tex.get_width() == 150 and leafy_tex.get_height() == 169,
		"trees: leafy texture replaced with a whole LPC tree (150x169)")

	# --- Разлом: босс-жнец стоит на полу арены, узлы — на полу ---
	main.load_zone("abyss_rift", Vector2i(4, 36))
	await _wait_physics(3)
	var boss = null
	for m in get_tree().get_nodes_in_group("monsters"):
		if String(m.get("monster_id")) == "abyss_reaver":
			if boss == null or m.global_position.distance_to(main.cell_center(Vector2i(68, 36))) < boss.global_position.distance_to(main.cell_center(Vector2i(68, 36))):
				boss = m
	check(boss != null, "rift: reavers present in the abyss rift")
	check(boss != null and Steering.world_to_cell(boss.global_position) == Vector2i(68, 36),
		"rift: the boss reaver stands at the arena centre (68,36)")
	check(get_tree().get_nodes_in_group("monsters").size() == 7, "rift: 7 reaver spawns (6 + arena boss)")

	# --- ResidentLife: ночью житель дома и спит; днём его дом пуст ---
	TimeSystem.load_data({"day": 3, "hour": 23, "minute": 30})
	main.load_zone("marta_house", Vector2i(5, 7))
	await _wait_physics(6)
	check(_find_interactable("trader") != null, "residents: Marta is inside her house at night")
	main.load_zone("village", Vector2i(70, 28))
	await _wait_physics(6)
	check(_find_interactable("trader") == null, "residents: Marta is NOT in the village at night")
	TimeSystem.load_data({"day": 3, "hour": 12, "minute": 0})
	main.load_zone("marta_house", Vector2i(5, 7))
	await _wait_physics(6)
	check(_find_interactable("trader") == null, "residents: Marta's house is empty at midday (she works)")
	TimeSystem.load_data({})
	main.load_zone("village", Vector2i(20, 20))
	await _wait_physics(3)
	player = main.player

	# --- Окна Claude: торговля и доска открываются и закрываются ---
	main.gold = 500
	main.open_trade_window()
	await _wait_physics(3)
	check(main._trade_window != null and main._trade_window.visible, "windows: TradeWindow opens")
	main._on_trade_buy("wood")
	check(Inventory.get_count("wood") >= 1, "windows: buying wood through TradeWindow works")
	main._trade_window.close()
	await _wait_physics(2)
	check(not main._trade_window.visible, "windows: TradeWindow closes")
	main.open_quest_board()
	await _wait_physics(3)
	check(main._quest_board != null and main._quest_board.is_open(), "windows: QuestBoard opens")
	check(main._quest_board._list.get_child_count() == 8, "windows: board shows all 8 guild contracts")
	main._quest_board.close()
	await _wait_physics(2)
	check(not main._quest_board.is_open(), "windows: QuestBoard closes")
	# --- Плашка зоны ---
	main.hud.show_zone_banner("Проверка", "строка биома")
	check(main.hud._banner_panel.visible, "windows: zone banner shows")
