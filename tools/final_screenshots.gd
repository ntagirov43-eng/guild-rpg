extends Node
## Свежие скриншоты после Этапов 1–2 (для финальной сборки): 166 — полоса
## выносливости в HUD, 167 — цифры урона над гончей, 168 — цифры урона над
## големом, 169 — телеграф рывка гончей, 170 — элитка с аурой, 171 — босс
## фаза 2, 172 — босс фаза 3. ПРАВИЛО: HP героя восстанавливается СРАЗУ
## после каждой загрузки зоны (до любых ожиданий) — иначе дикие монстры
## у точки спавна убивают его во время баннера, а мёртвого set_player_hp
## уже не воскрешает. Во время ожиданий камеры герой стоит вдали от
## монстров и подходит только на 3 кадра перед снимком.
## Запуск ТОЛЬКО с настоящим рендером:
##   timeout 240 xvfb-run -a godot --path . res://tools/final_screenshots.tscn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("FINAL SCREENSHOTS DONE")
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


func _find_monster(monster_id: String) -> Node:
	for m in get_tree().get_nodes_in_group("monsters"):
		if String(m.get("monster_id")) == monster_id and not bool(m.get("is_dead")):
			return m
	return null


func _elite_spawn_id(zone_id: String, monster_id: String, day: int) -> String:
	for x in range(1, 40):
		for y in range(1, 40):
			var sid := "spawn_%s:%d:%d" % [monster_id, x, y]
			if MonsterHardcoreData.roll_is_elite(zone_id, sid, day, false):
				return sid
	return ""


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
	var hud = main.hud

	# 166 — полоса выносливости в деревне (частично потрачена).
	player.set_stamina(55.0)
	hud.refresh()
	main.load_zone("village", Vector2i(18, 56))
	await _wait_sec(1.5)
	player = main.player
	player.set_stamina(55.0)
	hud.refresh()
	await _shot("res://screenshots/166_final_stamina_bar.png")

	# 167 — цифры урона над гончей (крит).
	main.load_zone("hound_forest", Vector2i(20, 50))
	player = main.player
	main.set_player_hp(main.player_max_hp)
	await _wait(10)
	player = main.player
	var hound := _find_monster("shadow_hound")
	if hound != null:
		player.global_position = (hound as Node2D).global_position + Vector2(40, 0)
		await _wait(2)
		hound.apply_combat_hit(28, CombatStatusData.DamageType.PHYSICAL, player.global_position, true)
		await _shot("res://screenshots/167_final_damage_numbers_hound.png")

	# 168 — цифры урона над големом (огонь).
	main.load_zone("mine", Vector2i(47, 36))
	player = main.player
	main.set_player_hp(main.player_max_hp)
	await _wait(10)
	player = main.player
	var golem := _find_monster("crystal_golem")
	if golem != null:
		player.global_position = (golem as Node2D).global_position + Vector2(60, 0)
		await _wait_sec(1.0)
		golem.apply_combat_hit(40, CombatStatusData.DamageType.FIRE, player.global_position, true)
		await _shot("res://screenshots/168_final_damage_numbers_golem.png")
	main.set_player_hp(main.player_max_hp)

	# 169 — телеграф рывка гончей (линия) во время замаха.
	main.load_zone("hound_forest", Vector2i(20, 50))
	player = main.player
	main.set_player_hp(main.player_max_hp)
	player.global_position = main.cell_center(Vector2i(60, 40))
	await _wait_sec(2.2)
	player = main.player
	main.set_player_hp(main.player_max_hp)
	var hound2 = main._spawn_monster(Vector2i(60, 40), "shadow_hound", _plain_spawn_id("hound_forest", "shadow_hound", main.game_day))
	if hound2 != null:
		player.global_position = (hound2 as Node2D).global_position + Vector2(400, 0)
		await _wait_sec(1.0)
		player.global_position = (hound2 as Node2D).global_position + Vector2(100, 0)
		await _wait(1)
		main.set_player_hp(main.player_max_hp)
		var hai = hound2.get("_ai")
		hai.set("_special_cd", 0.0)
		hai._try_start_special_windup((hound2 as Node2D).global_position, player.global_position, true)
		var hskill: Dictionary = MonsterHardcoreData.get_special_attack("shadow_hound")
		hound2._draw_skill_telegraph(hskill, (player.global_position - (hound2 as Node2D).global_position).normalized(), player.global_position)
		await _wait(3)
		await _shot("res://screenshots/169_final_hound_pounce_telegraph.png")

	# 170 — элитная гончая с золотой аурой.
	main.load_zone("hound_forest", Vector2i(20, 50))
	player = main.player
	main.set_player_hp(main.player_max_hp)
	player.global_position = main.cell_center(Vector2i(60, 40))
	await _wait_sec(3.5)
	player = main.player
	main.set_player_hp(main.player_max_hp)
	var esid := _elite_spawn_id("hound_forest", "shadow_hound", main.game_day)
	var elite = main._spawn_monster(Vector2i(24, 50), "shadow_hound", esid)
	await _wait(3)
	if elite != null:
		player.global_position = (elite as Node2D).global_position + Vector2(400, 20)
		await _wait_sec(0.5)
		player.global_position = (elite as Node2D).global_position + Vector2(80, 20)
		main.set_player_hp(main.player_max_hp)
		await _wait_sec(1.0)
		main.set_player_hp(main.player_max_hp)
		await _shot("res://screenshots/170_final_elite_hound_aura.png")

	# 171 — босс фаза 2 (телеграф кольца на переходе).
	# 172 — босс фаза 3 (телеграф катаклизма на переходе).
	main.load_zone("abyss_rift", Vector2i(60, 36))
	player = main.player
	main.set_player_hp(main.player_max_hp)
	player.global_position = main.cell_center(Vector2i(10, 10))
	await _wait_sec(2.2)
	player = main.player
	main.set_player_hp(main.player_max_hp)
	var boss_m = main._spawn_monster(Vector2i(68, 36), "abyss_reaver")
	await _wait(3)
	if boss_m != null:
		player.global_position = (boss_m as Node2D).global_position + Vector2(400, 60)
		await _wait(3)
		player.global_position = (boss_m as Node2D).global_position + Vector2(150, 60)
		main.set_player_hp(main.player_max_hp)
		boss_m.set("hp", 780)
		await _wait(3)
		main.set_player_hp(main.player_max_hp)
		await _shot("res://screenshots/171_final_boss_phase2_ring.png")
		player.global_position = (boss_m as Node2D).global_position + Vector2(150, 60)
		main.set_player_hp(main.player_max_hp)
		boss_m.set("hp", 360)
		await _wait(3)
		main.set_player_hp(main.player_max_hp)
		await _shot("res://screenshots/172_final_boss_phase3_cataclysm.png")
		main.set_player_hp(main.player_max_hp)
