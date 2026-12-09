extends Node
## Скриншоты этапа 3: меню VX Ace (обзор), древо навыков, экран GAME OVER
## («ВЫ ПОГИБЛИ» с кнопками; решение 2026-12-07 11:55). Запуск ТОЛЬКО с настоящим рендером:
##   timeout 180 xvfb-run -a godot --path . res://tests/skill_screenshots.tscn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("SCREENSHOTS DONE")
	get_tree().quit(0)


func _shot(path: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT: ", path, " ", img.get_size())


func _wait_sec(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _run() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	add_child(main)
	await _wait_sec(1.0)
	main.start_new_game()
	await _wait_sec(0.6)
	# Состояние для красивых кадров: уровень 10, несколько навыков изучено.
	SkillTree.load_data({"available_sp": 14, "highest_level_awarded": 10,
		"highest_rank_awarded": 2,
		"learned": ["m_u1_light_rad", "m_u2_light_dur", "m_u3_dig_glow", "m_c1_spark", "h_c1_vitality"]})
	SkillTree.sync_progression(10, 2, true)
	await _wait_sec(0.3)
	Events.menu_toggle_requested.emit()
	await _wait_sec(0.8)
	await _shot("res://screenshots/93_rpg_menu_overview.png")
	var menu = main.get("_rpg_menu")
	menu.open_menu(&"skill_tree")
	await _wait_sec(0.8)
	await _shot("res://screenshots/94_skill_tree.png")
	menu.close_menu()
	await _wait_sec(0.4)
	main.queue_free()
	await _wait_sec(0.5)
	# Экран GAME OVER: смерть в лесу, кадр — «ВЫ ПОГИБЛИ» с кнопками.
	var main2 = packed.instantiate()
	add_child(main2)
	await _wait_sec(1.0)
	main2.start_new_game()
	await _wait_sec(0.6)
	main2.load_zone("forest", Vector2i(10, 12))
	await _wait_sec(0.5)
	main2.set_player_hp(main2.player_max_hp)
	main2.note_attacker("Теневая гончая")
	main2.player.take_damage(99999)
	await _wait_sec(0.5)
	await _shot("res://screenshots/95_game_over_screen.png")
	main2.queue_free()
