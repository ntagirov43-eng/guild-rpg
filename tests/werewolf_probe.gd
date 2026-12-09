extends Node
## Проба оборотня + выносливости v2 (заход 2026-12-07, Gemini v2):
## StaminaSystem (юнит), рывок живого игрока, усиленная атака x1.15,
## спавн оборотня и стай, прыжок с телеграфом, награда ровно 155 XP,
## респавн через ZoneState (7 дней), клетки спавнов — свободный пол.
## Запуск: timeout 300 godot --headless --path . res://tests/werewolf_probe.tscn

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


func _find_werewolf() -> Node:
	for n in get_tree().get_nodes_in_group("monsters"):
		if String(n.get("monster_name")) == "Оборотень-преследователь":
			return n
	return null


func _count_werewolves() -> int:
	var c := 0
	for n in get_tree().get_nodes_in_group("monsters"):
		if String(n.get("monster_name")) == "Оборотень-преследователь":
			c += 1
	return c


func _find_plain_hound() -> Node:
	for n in get_tree().get_nodes_in_group("monsters"):
		if String(n.get("monster_id")) == "shadow_hound" and String(n.get("monster_name")) != "Оборотень-преследователь":
			return n
	return null


func _run() -> void:
	# ---------- 1) StaminaSystem: юнит-тесты (без сцены) ----------
	var st := StaminaSystem.new()
	st.sync_level(1)
	check(is_equal_approx(st.max_stamina, 100.0), "unit: max 100 на 1 ур. (+5/ур., живые)")
	check(is_equal_approx(st.stamina, 100.0), "unit: старт 100")
	check(is_equal_approx(st.consume_attack_boost(), 1.15), "unit: усиленный удар x1.15 при >= 10")
	check(is_equal_approx(st.stamina, 90.0), "unit: усиление стоило 10 (100 -> 90)")
	st.stamina = 5.0
	check(is_equal_approx(st.consume_attack_boost(), 1.0), "unit: при 5 усиления нет")
	check(is_equal_approx(st.stamina, 5.0), "unit: при 5 удар не тратит выносливость")
	# Рывок: стоимость, неуязвимость, откат.
	st.stamina = 100.0
	check(st.try_dodge(Vector2.RIGHT, Vector2.DOWN), "unit: рывок при 100")
	check(is_equal_approx(st.stamina, 74.0), "unit: рывок стоил 26 (100 -> 74)")
	check(st.is_invulnerable(), "unit: рывок даёт неуязвимость 0.24 с")
	check(not st.try_dodge(Vector2.RIGHT, Vector2.DOWN), "unit: второй рывок в откате запрещён")
	st.tick(0.3, false, false)
	check(not st.is_invulnerable(), "unit: неуязвимость 0.24 с истекла за 0.3 с")
	check(not st.try_dodge(Vector2.RIGHT, Vector2.DOWN), "unit: рывок в откате 0.55 с (0.3 с мало)")
	st.tick(0.3, false, false)
	check(st.try_dodge(Vector2.RIGHT, Vector2.DOWN), "unit: рывок снова после 0.6 с")
	# Реген: стоя 36/с (задержка 0.35 с), при ходьбе 22/с.
	st.tick(0.5, false, false) # гасим задержку после рывка
	st.stamina = 0.0
	for i in 120:
		st.tick(1.0 / 60.0, false, false)
	check(st.stamina > 55.0 and st.stamina < 65.0, "unit: реген стоя 36/с (~59 за 2 с, стало %.1f)" % st.stamina)
	st.stamina = 50.0
	for i in 60:
		st.tick(1.0 / 60.0, true, false)
	check(is_equal_approx(st.stamina, 72.0), "unit: реген при ходьбе 22/с (50 -> 72)")
	# Спринт: 11/с, реген заблокирован; блок на нуле, снятие при >= 8.
	st.stamina = 100.0
	for i in 60:
		st.tick(1.0 / 60.0, true, true)
	check(is_equal_approx(st.stamina, 89.0), "unit: спринт 11/с (100 -> 89), реген заблокирован")
	st.stamina = 5.0
	check(st.can_sprint(), "unit: спринт при 5 разрешён (блок — только после 0)")
	for i in 60:
		st.tick(1.0 / 60.0, true, true)
	check(is_equal_approx(st.stamina, 0.0), "unit: спринт досуха (5 -> 0)")
	check(not st.can_sprint(), "unit: спринт заблокирован на нуле")
	for i in 120:
		st.tick(1.0 / 60.0, false, false)
	check(st.can_sprint(), "unit: блок спринта снят при >= 8 (стало %.1f)" % st.stamina)
	# Убийство и уровень.
	st.stamina = 50.0
	st.on_monster_killed()
	check(is_equal_approx(st.stamina, 75.0), "unit: +25 за убийство (50 -> 75)")
	st.sync_level(5)
	check(is_equal_approx(st.max_stamina, 120.0), "unit: max 120 на 5 ур. (+5/ур.)")

	# ---------- 2) Живой игрок: рывок и неуязвимость ----------
	var main = _spawn_main()
	await _wait(5)
	main.start_new_game()
	await _wait(3)
	var player = main.player
	main.set_player_hp(main.player_max_hp)
	player.set_stamina(100.0)
	check(player.try_dodge(), "live: рывок игрока проходит при 100")
	check(is_equal_approx(player.get_stamina(), 74.0), "live: рывок стоил 26 (100 -> 74)")
	check(not player.try_dodge(), "live: второй рывок в откате запрещён")
	var hp0: int = main.player_hp
	player.take_damage(20, player.global_position + Vector2(50, 0))
	check(main.player_hp == hp0, "live: урон в неуязвимость рывка не прошёл (HP %d)" % main.player_hp)
	# Ждём кадрами, а не таймером: короткий create_timer(0.3) в headless
	# срабатывает уже через ~13 кадров (0.22 с) — раньше, чем спадёт
	# неуязвимость 0.24 с (15 кадров). 20 кадров = 0.33 с, наверняка.
	await _wait(20)
	var expected_dmg: int = BalanceSystem.damage_taken(20, main.get_player_defense())
	player.take_damage(20, player.global_position + Vector2(50, 0))
	check(main.player_hp == hp0 - expected_dmg, "live: после 0.24 с урон проходит (HP %d -> %d, ожидалось -%d)" % [hp0, main.player_hp, expected_dmg])
	main.set_player_hp(main.player_max_hp)

	# ---------- 3) Живой игрок: усиленная атака ----------
	main.load_zone("hound_forest", Vector2i(2, 35))
	await _wait(3)
	player = main.player
	main.set_player_hp(main.player_max_hp)
	var hound = _find_plain_hound()
	check(hound != null, "live: гончая найдена в hound_forest")
	if hound != null:
		var hhp: int = int(hound.get("hp"))
		player.global_position = (hound as Node2D).global_position + Vector2(-60, 0)
		await _wait(2)
		player.set_stamina(10.0)
		check(player.try_attack(), "live v2: удар при 10 проходит (атаки не блокируются)")
		check(is_equal_approx(player.get_stamina(), 0.0), "live v2: усиленный удар потратил 10 (10 -> 0)")
		check(int(hound.get("hp")) < hhp, "live v2: усиленный удар нанёс урон (%d -> %d)" % [hhp, int(hound.get("hp"))])

	# ---------- 4) Оборотень и стаи: состав, вой, аура ----------
	main.load_zone("hound_forest", Vector2i(2, 35))
	await _wait(3)
	player = main.player
	main.set_player_hp(main.player_max_hp)
	var all_m := get_tree().get_nodes_in_group("monsters")
	check(all_m.size() == 21, "spawn: hound_forest 8 + 12 стайных + 1 оборотень (стало %d)" % all_m.size())
	check(_count_werewolves() == 1, "spawn: ровно 1 оборотень в hound_forest")
	var ww = _find_werewolf()
	check(ww != null, "spawn: оборотень найден")
	if ww != null:
		check(int(ww.get("max_hp")) == 220 and int(ww.get("level")) == 3, "spawn: оборотень 220 HP, ур. 3")
		check(String(ww.get("monster_id")) == "shadow_hound", "spawn: monster_id оборотня — shadow_hound")
		var wdist: float = (ww as Node2D).global_position.distance_to(player.global_position)
		check(wdist > 1000.0, "spawn: оборотень далеко от входа (>1000 px, стало %.0f)" % wdist)
		await _wait(3)
		check(bool(ww.get("_announced")), "spawn: оборотень взвыл при входе (_announced)")
		# Аура: красный Sprite2D + красный PointLight2D — прямые дети.
		var has_aura := false
		var has_light := false
		for ch in ww.get_children():
			if ch is Sprite2D and (ch as Sprite2D).modulate.g < 0.2 and (ch as Sprite2D).modulate.r > 0.8:
				has_aura = true
			if ch is PointLight2D:
				has_light = true
		check(has_aura, "spawn: у оборотня багровая аура")
		check(has_light, "spawn: у оборотня красный свет")
		# Клетки спавнов — свободный пол (живая сетка Steering).
		var cells_ok := true
		for c in WolfPackSpawner.EXTRA_WOLVES["hound_forest"]:
			if Steering.snap_free(c, 0) != c:
				cells_ok = false
				print("BAD CELL hound_forest: ", c)
		for c in WolfPackSpawner.WEREWOLF_SPOTS["hound_forest"]:
			if Steering.snap_free(c, 0) != c:
				cells_ok = false
				print("BAD SPOT hound_forest: ", c)
		check(cells_ok, "spawn: все клетки волков и споты оборотня — свободный пол")

	# ---------- 5) Прыжок оборотня с телеграфом ----------
	if ww != null and is_instance_valid(ww):
		player.global_position = (ww as Node2D).global_position + Vector2(200, 0)
		var saw_windup := false
		for i in 360:
			main.set_player_hp(main.player_max_hp)
			if not is_instance_valid(ww):
				break
			var ind = ww.get("_indicator")
			if int(ww.get("_state")) == 1 or (ind != null and bool(ind.get("active"))):
				saw_windup = true
				break
			await get_tree().physics_frame
		check(saw_windup, "leap: оборотень показал телеграф прыжка (замах 0.42 с)")
		# После прыжка — восстановление и снова погоня (состояние не зависло).
		var state_ok := false
		for i in 180:
			main.set_player_hp(main.player_max_hp)
			if not is_instance_valid(ww):
				break
			if int(ww.get("_state")) == 0:
				state_ok = true
				break
			await get_tree().physics_frame
		check(state_ok, "leap: после прыжка оборотень вернулся в погоню")

	# ---------- 6) Награда: ровно 155 XP, лут, золото ----------
	ww = _find_werewolf()
	check(ww != null, "reward: оборотень жив перед убийством")
	if ww != null:
		var xp_before: int = Progress.get_xp()
		var gold_before: int = main.gold
		var claw_before: int = Inventory.get_count("stalker_claw")
		var fang_before: int = Inventory.get_count("hound_fang")
		var leather_before: int = Inventory.get_count("leather")
		player.global_position = (ww as Node2D).global_position + Vector2(-60, 0)
		await _wait(2)
		ww.take_damage(99999, player.global_position)
		await _wait(3)
		check(int(Progress.get_xp()) - xp_before == 155, "reward: ровно 155 XP (было %d, стало %d)" % [xp_before, int(Progress.get_xp())])
		check(Inventory.get_count("stalker_claw") - claw_before == 1, "reward: stalker_claw x1")
		check(Inventory.get_count("hound_fang") - fang_before >= 2, "reward: hound_fang x2+")
		check(Inventory.get_count("leather") - leather_before >= 2, "reward: leather x2+")
		check(main.gold - gold_before >= 45, "reward: золото +45 и больше (получено %d)" % (main.gold - gold_before))
		check(not ZoneState.is_available("hound_forest", "werewolf_hunter:hound_forest"), "respawn: оборотень помечен мёртвым в ZoneState")

	# ---------- 7) Респавн: тот же день — нет, через 7 дней — есть ----------
	main.load_zone("hound_forest", Vector2i(2, 35))
	await _wait(3)
	check(_count_werewolves() == 0, "respawn: в тот же день оборотня нет")
	ZoneState.on_new_day(main.game_day + 7)
	main.load_zone("hound_forest", Vector2i(2, 35))
	await _wait(3)
	check(_count_werewolves() == 1, "respawn: через 7 дней оборотень вернулся")
	check(get_tree().get_nodes_in_group("monsters").size() == 21, "respawn: через 7 дней снова 21 монстр")

	# ---------- 8) west_thicket: 16 волков + оборотень 4 ур. / 265 HP ----------
	main.load_zone("west_thicket", Vector2i(2, 35))
	await _wait(3)
	player = main.player
	main.set_player_hp(main.player_max_hp)
	check(get_tree().get_nodes_in_group("monsters").size() == 17, "spawn: west_thicket 8 + 8 стайных + 1 оборотень")
	ww = _find_werewolf()
	check(ww != null, "spawn: оборотень есть и в west_thicket")
	if ww != null:
		check(int(ww.get("level")) == 4 and int(ww.get("max_hp")) == 265, "spawn: оборотень west_thicket ур. 4 / 265 HP (бонус +1)")
		var cells_ok2 := true
		for c in WolfPackSpawner.EXTRA_WOLVES["west_thicket"]:
			if Steering.snap_free(c, 0) != c:
				cells_ok2 = false
				print("BAD CELL west_thicket: ", c)
		for c in WolfPackSpawner.WEREWOLF_SPOTS["west_thicket"]:
			if Steering.snap_free(c, 0) != c:
				cells_ok2 = false
				print("BAD SPOT west_thicket: ", c)
		check(cells_ok2, "spawn: все клетки west_thicket — свободный пол")
