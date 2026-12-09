extends Node
## Проверка дефектов карты (часть 1, 2026-12-07): зелёные квадраты в пустошах,
## рябь травы, чёрная полоса дороги, круги пней. Только скриншоты, код игры
## не трогает. Запуск ТОЛЬКО с настоящим рендером:
##   timeout 180 xvfb-run -a godot --path . res://tools/map_check_shots.tscn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("MAP CHECK SHOTS DONE")
	get_tree().quit(0)


func _shot(path: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT: ", path, " ", img.get_size())


func _wait_sec(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _place(main: Node, cell: Vector2i) -> void:
	var player = main.player
	main.set_player_hp(main.player_max_hp)
	player.global_position = Vector2(cell) * 32.0 + Vector2(16, 16)
	var cam := player.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.reset_smoothing()


func _run() -> void:
	TimeSystem.frozen = true
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	add_child(main)
	await _wait_sec(1.0)
	main.start_new_game()
	await _wait_sec(0.6)

	# 173 — деревня, дороги у гильдии (чёрная полоса?).
	main.load_zone("village", Vector2i(34, 19))
	await _wait_sec(1.5)
	_place(main, Vector2i(34, 19))
	await _wait_sec(1.2)
	await _shot("res://screenshots/173_mapcheck_village_roads.png")

	# 174 — лес, трава (рябь?).
	main.load_zone("forest", Vector2i(48, 36))
	await _wait_sec(1.5)
	_place(main, Vector2i(48, 36))
	await _wait_sec(1.2)
	await _shot("res://screenshots/174_mapcheck_forest_grass.png")

	# 175 — пепельные пустоши (зелёные квадраты?).
	main.load_zone("ash_wastes", Vector2i(48, 36))
	await _wait_sec(1.5)
	_place(main, Vector2i(48, 36))
	await _wait_sec(1.2)
	await _shot("res://screenshots/175_mapcheck_ash_wastes.png")

	# 176 — деревня, обзор с высоты (круги пней?).
	main.load_zone("village", Vector2i(48, 36))
	await _wait_sec(1.5)
	_place(main, Vector2i(48, 36))
	var player = main.player
	var cam := player.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.zoom = Vector2.ONE * 0.6
		cam.reset_smoothing()
	await _wait_sec(1.2)
	await _shot("res://screenshots/176_mapcheck_village_overview.png")
