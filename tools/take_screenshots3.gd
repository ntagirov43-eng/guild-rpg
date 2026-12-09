extends Node
## Скриншоты РЕДО-ПРОХОДА 2 настоящим рендером (Xvfb): деревня 96×72,
## Разлом с боссом на арене, торговля окном TradeWindow, сюжетный диалог
## нижней полосой DialogWindow2, дом Марты ночью со спящей жительницей,
## экран GAME OVER. Запуск:
## xvfb-run -a godot --path . res://tools/screenshot3.tscn

var _main: Node


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(1.0).timeout
	_main.start_new_game()
	await get_tree().create_timer(0.4).timeout

	# --- Деревня 96×72: широкий план от площади (зум 0.45) ---
	_main.load_zone("village", Vector2i(46, 34))
	await get_tree().create_timer(0.6).timeout
	_set_zoom(0.45)
	await get_tree().create_timer(2.6).timeout # плашка зоны ещё видна в кадре
	await _snap("30_village_big")
	_set_zoom(1.0)

	# --- Разлом Бездны: босс-жнец на арене (68,36) ---
	_main.load_zone("abyss_rift", Vector2i(63, 36))
	await get_tree().create_timer(0.6).timeout
	_set_zoom(1.3)
	await get_tree().create_timer(0.4).timeout
	await _snap("31_rift_boss")
	_set_zoom(1.0)

	# --- Торговля: новое окно TradeWindow у Марты ---
	_main.load_zone("village", Vector2i(70, 20))
	Inventory.add_item("hound_meat", 3)
	Inventory.add_item("hound_fang", 1)
	Inventory.add_item("leather", 4)
	_main.gold = 350
	await get_tree().create_timer(0.4).timeout
	_main.open_trade_window()
	await get_tree().create_timer(0.7).timeout
	await _snap("32_trade_window")
	_main._trade_window.close()
	await get_tree().create_timer(0.3).timeout

	# --- Сюжетный диалог: нижняя полоса DialogWindow2 (Том, story_01) ---
	_main.handle_interaction("villager")
	await get_tree().create_timer(1.2).timeout # пара букв печатного эффекта
	await _snap("33_dialogue_bar")
	# Долистать диалог до конца, чтобы игра пошла дальше.
	for i in 16:
		if not _main.hud.is_dialogue_active():
			break
		_main.hud.advance_dialogue()
		await get_tree().create_timer(0.25).timeout
	await get_tree().create_timer(0.3).timeout

	# --- Дом Марты ночью: жительница спит, над ней «Zzz» ---
	TimeSystem.load_data({"day": 2, "hour": 23, "minute": 30})
	_main.load_zone("marta_house", Vector2i(5, 4))
	await get_tree().create_timer(1.6).timeout # ResidentLife доводит её до кровати
	_set_zoom(1.4)
	await get_tree().create_timer(0.4).timeout
	await _snap("34_resident_night")
	_set_zoom(1.0)
	TimeSystem.load_data({})

	# --- Экран GAME OVER ---
	_main.load_zone("forest", Vector2i(10, 12))
	await get_tree().create_timer(0.5).timeout
	_main.set_player_hp(_main.player_max_hp)
	_main.save_game()
	_main.note_attacker("Теневая гончая")
	_main.player.take_damage(99999)
	await get_tree().create_timer(0.5).timeout # экран «ВЫ ПОГИБЛИ» с кнопками
	await _snap("35_game_over")

	print("screenshots3 done")
	get_tree().quit(0)


func _set_zoom(z: float) -> void:
	var cam := _main.player.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.zoom = Vector2.ONE * z


func _snap(snap_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://screenshots/%s.png" % snap_name)
	print("saved ", snap_name)
