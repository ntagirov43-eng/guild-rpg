extends Node
## Скриншоты Этапа 1 (Система урона): 158 — полоса выносливости в HUD,
## 159 — цифры урона над гончей и големом, 160 — метки статусов (монстр +
## строка статусов героя в HUD). Запуск ТОЛЬКО с настоящим рендером:
##   timeout 180 xvfb-run -a godot --path . res://tools/combat_screenshots.tscn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("COMBAT SCREENSHOTS DONE")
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

	# 158 — полоса выносливости в деревне (частично потрачена).
	player.set_stamina(55.0)
	hud.refresh()
	main.load_zone("village", Vector2i(18, 56))
	await _wait_sec(1.5)
	player = main.player # load_zone перерождает игрока (_spawn_player)
	player.set_stamina(55.0)
	hud.refresh()
	await _shot("res://screenshots/158_combat_stamina_bar.png")

	# 159 — цифры урона над гончей (крит) и големом.
	main.load_zone("hound_forest", Vector2i(20, 50))
	await _wait(10)
	player = main.player # load_zone перерождает игрока (_spawn_player)
	var hound := _find_monster("shadow_hound")
	if hound != null:
		player.global_position = (hound as Node2D).global_position + Vector2(40, 0)
		await _wait(2)
		hound.apply_combat_hit(28, CombatStatusData.DamageType.PHYSICAL, player.global_position, true)
		await _shot("res://screenshots/159_combat_damage_numbers_hound.png")
	main.load_zone("mine", Vector2i(47, 36))
	await _wait(10)
	player = main.player # load_zone перерождает игрока (_spawn_player)
	var golem := _find_monster("crystal_golem")
	if golem != null:
		player.global_position = (golem as Node2D).global_position + Vector2(60, 0)
		await _wait_sec(1.0) # камера (smoothing) должна доехать до героя
		golem.apply_combat_hit(40, CombatStatusData.DamageType.FIRE, player.global_position, true)
		await _shot("res://screenshots/159b_combat_damage_numbers_golem.png")

	# 160 — метки статусов: ожог на големе + яд у героя (строка статусов HUD).
	if golem != null and is_instance_valid(golem) and not bool(golem.get("is_dead")):
		golem.apply_status_effect(CombatStatusData.StatusEffect.BURN, 6.0, 5.0, "shot")
	player.apply_status(CombatStatusData.StatusEffect.POISON, 6.0, 3.0, "shot")
	player.set_stamina(70.0)
	hud.refresh()
	await _wait_sec(0.6)
	await _shot("res://screenshots/160_combat_status_labels.png")
