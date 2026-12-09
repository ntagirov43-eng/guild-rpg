extends Node
## Скриншоты Этапа 2 (Сильные монстры): 161 — телеграф рывка гончей,
## 162 — панцирь ползуна, 163 — элитка с аурой, 164 — босс фаза 2,
## 165 — босс фаза 3. Запуск ТОЛЬКО с настоящим рендером:
##   timeout 180 xvfb-run -a godot --path . res://tools/monster_screenshots.tscn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("MONSTER SCREENSHOTS DONE")
	get_tree().quit(0)


func _shot(path: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT: ", path, " ", img.get_size())


func _wait_sec(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _find_plain(monster_id: String) -> Node:
	for m in get_tree().get_nodes_in_group("monsters"):
		if String(m.get("monster_id")) == monster_id and not bool(m.get("is_elite")) and not bool(m.get("is_boss")) and not bool(m.get("is_dead")):
			return m
	return null


func _elite_spawn_id(zone_id: String, monster_id: String, day: int) -> String:
	for x in range(1, 40):
		for y in range(1, 40):
			var sid := "spawn_%s:%d:%d" % [monster_id, x, y]
			if MonsterHardcoreData.roll_is_elite(zone_id, sid, day, false):
				return sid
	return ""


## Первый НЕэлитный спавн вида (для кадров с базовыми статами).
func _plain_spawn_id(zone_id: String, monster_id: String, day: int) -> String:
	for x in range(1, 40):
		for y in range(1, 40):
			var sid := "spawn_%s:%d:%d" % [monster_id, x, y]
			if not MonsterHardcoreData.roll_is_elite(zone_id, sid, day, false):
				return sid
	return ""


func _run() -> void:
	TimeSystem.frozen = true
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	add_child(main)
	await _wait_sec(1.0)
	main.start_new_game()
	await _wait_sec(0.6)
	var player = main.player

	# 161 — телеграф рывка гончей (линия) во время замаха.
	# Баннер зоны живёт 2.0 с — ждём его; замах 0.55 с — снимаем СРАЗУ
	# (3 кадра), иначе телеграф гаснет до кадра.
	# Гончая — СВЕЖАЯ ( _spawn_monster) в тихом месте (60,40): у дикой
	# к этому моменту мог сработать кулдаун спец-атаки, а дикие гончие
	# у спавна (20,50) лезут в кадр и перебивают телеграф своими.
	main.load_zone("hound_forest", Vector2i(20, 50))
	await _wait_sec(2.2)
	player = main.player
	main.set_player_hp(main.player_max_hp)
	var hound = main._spawn_monster(Vector2i(60, 40), "shadow_hound", _plain_spawn_id("hound_forest", "shadow_hound", main.game_day))
	if hound != null:
		player.global_position = (hound as Node2D).global_position + Vector2(100, 0)
		await _wait_sec(1.0) # камера (smoothing) доезжает ~1300 px до героя
		if not hound._sees_player(player):
			player.global_position = (hound as Node2D).global_position + Vector2(0, 100)
			await _wait_sec(1.0)
		# Гончая за время ожидания подходит вплотную — рывок требует
		# дистанции 52..155: ставим героя ровно в 100 px от ТЕКУЩЕЙ
		# позиции гончей, иначе _try_start вернёт false и телеграф
		# погасит следующий же кадр _physics_process.
		# Заодно сбрасываем кулдаун спец-атаки: за 1.0 с ожидания камеры
		# гончая успевает исполнить рывок сама и уйти в _special_cd=5 с.
		player.global_position = (hound as Node2D).global_position + Vector2(100, 0)
		await _wait(1)
		if not hound._sees_player(player):
			player.global_position = (hound as Node2D).global_position + Vector2(0, 100)
			await _wait(1)
		var hai = hound.get("_ai")
		hai.set("_special_cd", 0.0)
		hai._try_start_special_windup((hound as Node2D).global_position, player.global_position, true)
		var hskill: Dictionary = MonsterHardcoreData.get_special_attack("shadow_hound")
		hound._draw_skill_telegraph(hskill, (player.global_position - (hound as Node2D).global_position).normalized(), player.global_position)
		await _wait(3)
		await _shot("res://screenshots/161_monster_hound_pounce_telegraph.png")

	# 162 — панцирь ползуна (серо-синий тинт + сообщение). Панцирь живёт
	# 3.5 с — снять можно не торопясь, главное дождаться ухода баннера.
	# Ползун — свежий, в тихой середине карты (60,35): группы ползунов
	# на севере (y 9–13) и юге (y 54–63), середина пуста — никто не
	# сходится к герою и не загораживает кадр своими плашками.
	main.load_zone("ash_wastes", Vector2i(48, 59))
	await _wait_sec(2.2)
	player = main.player
	main.set_player_hp(main.player_max_hp)
	var crawler = main._spawn_monster(Vector2i(60, 35), "ash_crawler", _plain_spawn_id("ash_wastes", "ash_crawler", main.game_day))
	if crawler != null:
		player.global_position = (crawler as Node2D).global_position + Vector2(64, 0)
		await _wait_sec(1.0) # камера (smoothing) доезжает до героя
		player.global_position = (crawler as Node2D).global_position + Vector2(64, 0)
		await _wait(2)
		crawler.apply_combat_hit(70, CombatStatusData.DamageType.PHYSICAL, player.global_position)
		await _wait(3)
		await _shot("res://screenshots/162_monster_crawler_shell.png")

	# 163 — элитная гончая с золотой аурой. Сообщение о панцире живёт
	# 3.0 с — ждём 3.5 с после загрузки, чтобы кадр был чистым.
	main.load_zone("hound_forest", Vector2i(20, 50))
	await _wait_sec(3.5)
	player = main.player
	main.set_player_hp(main.player_max_hp)
	var esid := _elite_spawn_id("hound_forest", "shadow_hound", main.game_day)
	var elite = main._spawn_monster(Vector2i(24, 50), "shadow_hound", esid)
	await _wait(3)
	if elite != null:
		player.global_position = (elite as Node2D).global_position + Vector2(80, 20)
		await _wait_sec(1.0) # камера (smoothing) должна доехать до героя
		await _shot("res://screenshots/163_monster_elite_hound_aura.png")

	# 164 — босс фаза 2 (телеграф кольца на переходе).
	# 165 — босс фаза 3 (телеграф катаклизма на переходе).
	# Замахи 0.80/0.85 с — снимаем СРАЗУ (3 кадра); игрок на 161 px —
	# вне радиусов кольца/катаклизма, но босс догоняет, поэтому HP
	# обновляем перед каждым кадром.
	main.load_zone("abyss_rift", Vector2i(60, 36))
	await _wait_sec(2.2)
	player = main.player
	main.set_player_hp(main.player_max_hp)
	var boss_m = main._spawn_monster(Vector2i(68, 36), "abyss_reaver")
	await _wait(3)
	if boss_m != null:
		player.global_position = (boss_m as Node2D).global_position + Vector2(150, 60)
		await _wait(3)
		main.set_player_hp(main.player_max_hp)
		boss_m.set("hp", 780)
		await _wait(3)
		await _shot("res://screenshots/164_monster_boss_phase2_ring.png")
		main.set_player_hp(main.player_max_hp)
		boss_m.set("hp", 360)
		await _wait(3)
		await _shot("res://screenshots/165_monster_boss_phase3_cataclysm.png")
		main.set_player_hp(main.player_max_hp)
