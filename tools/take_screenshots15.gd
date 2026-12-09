extends Node
## Скриншоты нового арта (комплект Gemini): деревня днём, дом Антонио,
## лес с гончей (ходьба + атака), шахта с копаемым камнем.
## xvfb-run -a godot --path . res://tools/screenshot15.tscn

var _main: Node


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(1.0).timeout
	_main.start_new_game()
	await get_tree().create_timer(0.4).timeout
	_keep_alive()
	TimeSystem.load_data({"day": 1, "hour": 10, "minute": 0})

	# Деревня: гильдия, дома, фонтан, забор, жители.
	_main.load_zone("village", Vector2i(47, 21))
	await get_tree().create_timer(2.5).timeout
	await _snap("96_village_new_art")

	# Дом Антонио: станции (верстак, алхимия, книга заклинаний).
	_main.load_zone("house_interior", Vector2i(5, 7))
	await get_tree().create_timer(2.5).timeout
	await _snap("97_hero_house_stations")

	# Охотничьи угодья: подойти к гончей, кадр ходьбы и кадр атаки.
	_main.load_zone("hound_forest", Vector2i(6, 35))
	await get_tree().create_timer(1.5).timeout
	var hound: Node2D = null
	for m in get_tree().get_nodes_in_group("monsters"):
		hound = m
		break
	if hound != null and _main.player != null:
		_main.player.global_position = hound.global_position + Vector2(-120, 30)
		await get_tree().create_timer(1.2).timeout
		await _snap("98_hound_forest_monster")
		Input.action_press("move_right")
		await get_tree().create_timer(0.45).timeout
		await _snap("100_walk_frame")
		Input.action_release("move_right")
		_main.player.global_position = hound.global_position + Vector2(-52, 0)
		await get_tree().create_timer(0.3).timeout
		_main.player.try_attack()
		await get_tree().create_timer(0.18).timeout
		await _snap("101_attack_frame")

	# Шахта, уровень 3: копаемый камень и узлы рядом.
	TimeSystem.load_data({"day": 1, "hour": 12, "minute": 0})
	_main.load_zone("mine_depth_3", Vector2i(48, 35))
	await get_tree().create_timer(2.0).timeout
	if not _main._dig_nodes.is_empty() and _main.player != null:
		var cell: Vector2i = _main._dig_nodes.keys()[0]
		_main.player.global_position = _main.cell_center(cell) + Vector2(-64, 40)
		await get_tree().create_timer(1.2).timeout
	await _snap("99_mine_dig_stone")

	get_tree().quit()


## Герой не должен погибнуть от монстров, пока идут съёмки.
func _keep_alive() -> void:
	while is_inside_tree():
		if _main and _main.player:
			_main.set_player_hp(_main.player_max_hp)
		await get_tree().create_timer(0.25).timeout


func _snap(snap_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://screenshots/%s.png" % snap_name)
	print("saved ", snap_name)
