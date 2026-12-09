extends Node
## Социальная система (часть 3, 2026-12-07): дружба, подарки, помощь,
## прогулки жителей по живым маршрутам MapLayout, уступка ResidentLife.
## Запуск: godot --headless --path . res://tests/social_probe.tscn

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


func _wait_sec(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _spawn_main() -> Node:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var m = packed.instantiate()
	add_child(m)
	return m


func _find_action(actions: Array, needle: String) -> Dictionary:
	for a_var: Variant in actions:
		var a: Dictionary = a_var
		if String(a.get("label", "")).contains(needle):
			return a
	return {}


func _labels_under(root: Node) -> Array[Label]:
	var out: Array[Label] = []
	if root is Label:
		out.append(root as Label)
	for c in root.get_children():
		out.append_array(_labels_under(c))
	return out


func _label_with_text(root: Node, needle: String) -> Label:
	for l in _labels_under(root):
		if String(l.text).contains(needle):
			return l
	return null


func _run() -> void:
	TimeSystem.frozen = true
	var main = _spawn_main()
	await _wait(5)
	main.start_new_game()
	await _wait_sec(0.5)

	var social: Node = main.get("_social")
	check(social != null, "social: узел _social создан в main._ready")
	if social == null:
		return
	check(Events.has_signal("trust_changed"), "social: сигнал Events.trust_changed существует")

	var last_trust := {"npc": "", "value": -1}
	Events.trust_changed.connect(func(npc_id: String, value: int) -> void:
		last_trust["npc"] = npc_id
		last_trust["value"] = value)

	# ---------- 1. день, улица: все 6 жителей на месте, без дублей ----------
	# 16:30 — единственный час, когда все 6 на улице: Марта 13:15–18:00,
	# Том 12:45–18:00, Анна 14:00–17:00, Олег 16:00–18:00, Борис/Фёдор 13:00–18:00.
	TimeSystem.load_data({"day": 1, "hour": 16, "minute": 30})
	await _wait_sec(2.0)
	var actors: Dictionary = main.get("_life_actors")
	check(actors.size() == 6, "social street: 6 жителей в деревне днём (есть %d)" % actors.size())
	var nodes: Array = []
	var all_valid := true
	for npc_id in actors.keys():
		var n: Node = (actors[npc_id] as Dictionary).get("node") as Node
		if n == null or not is_instance_valid(n):
			all_valid = false
		elif nodes.has(n):
			all_valid = false
		else:
			nodes.append(n)
	check(all_valid and nodes.size() == 6, "social street: узлы жителей валидны и без дублей")

	# ---------- 2. прогулка: позиция меняется, анимация walk_, флаг ведётся ----------
	var driven := 0
	for npc_id in actors.keys():
		if bool((actors[npc_id] as Dictionary).get("social_driving", false)):
			driven += 1
	check(driven >= 1, "social stroll: соц-тик ведёт жителей (ведомых: %d)" % driven)
	var marta: Dictionary = actors.get("marta", {})
	var marta_node := marta.get("node") as Node2D
	var p0: Vector2 = marta_node.global_position if marta_node != null else Vector2.ZERO
	var max_move := 0.0
	var saw_walk := false
	# Окно 8 с: Марта ждёт на точках до wait_sec*1.4 = 5.6 с, и 4-секундное
	# окно могло целиком попасть в ожидание (флейк 16–19 px против порога 20).
	# За 8 с она гарантированно идёт хотя бы часть времени.
	for i in 32:
		await _wait_sec(0.25)
		if marta_node == null or not is_instance_valid(marta_node):
			break
		max_move = maxf(max_move, marta_node.global_position.distance_to(p0))
		var spr := marta_node.get("anim_sprite") as AnimatedSprite2D
		if spr != null and String(spr.animation).begins_with("walk_"):
			saw_walk = true
	check(max_move > 20.0, "social stroll: Марта движется по маршруту (сдвиг %.0f px за 8 с)" % max_move)
	check(saw_walk, "social stroll: у Марты видна анимация walk_*")

	# ---------- 3. приветствие: облачко речи при подходе игрока ----------
	if marta_node != null and is_instance_valid(marta_node):
		var st: Dictionary = social.get("_stroll_state")
		if st.has("marta"):
			(st["marta"] as Dictionary)["bubble_cd"] = 0.0
			(st["marta"] as Dictionary)["greeted_cd"] = 0.0
		var player := main.get("player") as Node2D
		var saved_pos: Vector2 = player.global_position
		player.global_position = marta_node.global_position + Vector2(40, 0)
		var bubbled := false
		for i in 10:
			await _wait_sec(0.2)
			if marta_node.get_node_or_null("SpeechBubble") != null:
				bubbled = true
				break
		check(bubbled, "social greet: у Марты появляется облачко речи при подходе игрока")
		player.global_position = saved_pos
		await _wait_sec(0.5)

	# ---------- 4. разговор по душам удалён: кнопки «Поговорить» нет ----------
	var acts: Array = main._resident_actions("marta")
	var talk: Dictionary = _find_action(acts, "Поговорить")
	check(talk.is_empty(), "social talk: кнопки разговора у Марты больше нет (deep_talk удалён)")
	check(social.get_trust("marta") == 0, "social talk: доверие Марты 0 без разговора")

	# ---------- 5. подарок: +15, предмет уходит из сумки, повтор недоступен ----------
	Inventory.add_item("berry", 2)
	acts = main._resident_actions("marta")
	var gift: Dictionary = _find_action(acts, "Подарить")
	check(not gift.is_empty() and not bool(gift.get("disabled", true)), "social gift: кнопка подарка активна, когда ягода в сумке")
	(gift.get("action", Callable()) as Callable).call()
	check(social.get_trust("marta") == 15, "social gift: доверие Марты 15 после подарка (0+15, есть %d)" % social.get_trust("marta"))
	check(Inventory.get_count("berry") == 1, "social gift: ягода реально ушла из сумки (осталась 1)")
	acts = main._resident_actions("marta")
	gift = _find_action(acts, "Подарить")
	check(bool(gift.get("disabled", false)), "social gift: второй подарок в тот же день недоступен")

	# ---------- 6. подарок без предмета: кнопка показывает любимые, недоступна ----------
	for gid in ["ore", "crystal", "golem_core"]:
		while Inventory.get_count(gid) > 0:
			Inventory.remove_item(gid, 1)
	acts = main._resident_actions("oleg")
	gift = _find_action(acts, "Подарок жителю")
	check(not gift.is_empty() and bool(gift.get("disabled", false)) and String(gift.get("label", "")).contains("любит:"),
		"social gift: без предмета в сумке — кнопка недоступна и показывает любимые")

	# ---------- 7. помощь Эдварда: +15 GP, второй раз в день недоступна ----------
	social.add_trust("edward", 45)
	var gp_before: int = main.guild_system.guild_points
	acts = main._resident_actions("edward")
	var favor: Dictionary = _find_action(acts, "Рекомендация")
	check(not favor.is_empty() and not bool(favor.get("disabled", true)), "social favor: помощь Эдварда открыта при доверии 45")
	(favor.get("action", Callable()) as Callable).call()
	check(main.guild_system.guild_points == gp_before + 15, "social favor: +15 очков гильдии у Эдварда (было %d, стало %d)" % [gp_before, main.guild_system.guild_points])
	acts = main._resident_actions("edward")
	favor = _find_action(acts, "Рекомендация")
	check(bool(favor.get("disabled", false)), "social favor: вторая помощь Эдварда в тот же день недоступна")

	# ---------- 8. помощь Анны: предмет + лечение ----------
	social.add_trust("anna", 45)
	main.set_player_hp(20)
	await _wait(3)
	var hp_before: int = int(main.get("player_hp"))
	var herb_before: int = Inventory.get_count("herb")
	acts = main._resident_actions("anna")
	favor = _find_action(acts, "Травяной отвар")
	check(not favor.is_empty() and not bool(favor.get("disabled", true)), "social favor: помощь Анны открыта при доверии 45")
	(favor.get("action", Callable()) as Callable).call()
	check(int(main.get("player_hp")) == hp_before + 45, "social favor: Анна вылечила +45 HP (было %d, стало %d)" % [hp_before, int(main.get("player_hp"))])
	check(Inventory.get_count("herb") == herb_before + 1, "social favor: Анна дала 1 траву (было %d, стало %d)" % [herb_before, Inventory.get_count("herb")])

	# ---------- 9. доверие от торговли: +2, дневной кап +10 ----------
	social._add_trade_trust("marta", 2)
	check(social.get_trust("marta") == 17, "social trade: +2 к доверию за сделку (15→17)")
	for i in 5:
		social._add_trade_trust("marta", 2)
	check(social.get_trust("marta") == 25, "social trade: дневной кап +10 от торговли (15+10=25)")

	# ---------- 10. сейв/загрузка: trust/gifted/favor переживают цикл ----------
	var bucket := {}
	Events.save_collect.emit(bucket)
	check(bucket.has("social_village"), "social save: save_collect кладёт social_village")
	check(int((bucket["social_village"] as Dictionary).get("trust", {}).get("marta", -1)) == 25,
		"social save: в бакете доверие Марты 25")
	social.load_data({})
	check(social.get_trust("marta") == 0, "social save: сброс load_data({}) обнуляет доверие")
	Events.load_apply.emit(bucket)
	check(social.get_trust("marta") == 25, "social save: load_apply возвращает доверие Марты 25")
	check(social.get_trust("edward") == 45 and social.get_trust("anna") == 45,
		"social save: доверие Эдварда/Анны (45/45) пережило цикл")
	# Полный цикл через диск: сохранить → сбросить → загрузить.
	check(main.save_game(), "social save: save_game() на диск — ok")
	social.load_data({})
	check(social.get_trust("marta") == 0, "social save: перед загрузкой с диска доверие 0")
	check(main.load_game(), "social save: load_game() с диска — ok")
	check(social.get_trust("marta") == 25, "social save: после load_game() доверие Марты 25")
	check(social.get_trust("edward") == 45, "social save: после load_game() доверие Эдварда 45")

	# ---------- 11. ночь: тик никого не водит ----------
	TimeSystem.load_data({"day": 1, "hour": 22, "minute": 0})
	await _wait_sec(2.0)
	actors = main.get("_life_actors")
	var night_driven := 0
	for npc_id in actors.keys():
		if bool((actors[npc_id] as Dictionary).get("social_driving", false)):
			night_driven += 1
	check(night_driven == 0, "social night: ночью никто не ведом соц-тиком (ведомых: %d)" % night_driven)
	check(not social.tick_village_actors(main, 0.1), "social night: tick_village_actors ночью возвращает false")

	# ---------- 12. уступка ResidentLife: go_home ведёт не соц-тик ----------
	TimeSystem.load_data({"day": 1, "hour": 11, "minute": 50})
	await _wait_sec(2.0)
	TimeSystem.advance(15) # 12:05 — Том/Борис/Фёдор идут есть (go_home к двери)
	var saw_go_home := false
	var go_home_driven := false
	for i in 30:
		await _wait_sec(0.1)
		actors = main.get("_life_actors")
		for npc_id in actors.keys():
			var a: Dictionary = actors[npc_id]
			var act_name := String((a.get("reply", {}) as Dictionary).get("activity", ""))
			if act_name == "go_home" or act_name == "go_out" or act_name == "sleep":
				saw_go_home = true
				if bool(a.get("social_driving", false)):
					go_home_driven = true
	check(saw_go_home, "social yield: пойман житель с activity go_home/go_out/sleep при смене плана")
	check(not go_home_driven, "social yield: жителя с go_home/go_out/sleep соц-тик НЕ водит")

	# ---------- 13. Эдвард: соц-кнопки в guild_interior через StationWindow ----------
	acts = main._resident_actions("edward")
	talk = _find_action(acts, "Рекомендация")
	check(not talk.is_empty(), "social edward: соц-кнопки Эдварда строятся независимо от зоны")
	main.load_zone("guild_interior", Vector2i(10, 5))
	await _wait_sec(1.0)
	main._open_resident_window("edward")
	await _wait_sec(0.8)
	var win: Node = main.get("_station_window")
	var lbl: Label = _label_with_text(win, "Поговорить по душам") if win != null else null
	check(lbl == null, "social edward: удалённой кнопки разговора на панели больше нет")
	var lbl2: Label = _label_with_text(win, "Рекомендация главы гильдии") if win != null else null
	check(lbl2 != null, "social edward: панель Эдварда в гильдии показывает помощь")
	if win != null and win.has_method("close_window"):
		win.close_window()
	await _wait_sec(0.3)
