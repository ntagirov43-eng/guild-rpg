extends Node
## Проверка совпадения дверей: герой стоит прямо на дверной клетке каждого
## нового дома (house_2..5), зум 2.2 — арка/дверь спрайта должна накрыть
## клетку героя. Запуск: xvfb-run -a godot --path . res://tools/screenshot11.tscn

var _main: Node


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(1.0).timeout
	_main.start_new_game()
	await get_tree().create_timer(0.4).timeout

	_main.load_zone("village", Vector2i(48, 36))
	await get_tree().create_timer(0.6).timeout
	await get_tree().create_timer(2.4).timeout # плашка зоны

	# Дверные клетки: Марта (82,28), Том (84,48), Анна (62,49), Олег (58,10).
	await _shoot_door(Vector2i(82, 28), "75_door_marta")
	await _shoot_door(Vector2i(84, 48), "76_door_tom")
	await _shoot_door(Vector2i(62, 49), "77_door_anna")
	await _shoot_door(Vector2i(58, 10), "78_door_oleg")

	print("screenshots11 done")
	get_tree().quit(0)


func _shoot_door(door_cell: Vector2i, snap_name: String) -> void:
	_main.player.global_position = Vector2(door_cell) * 32.0 + Vector2(16, 16)
	_set_zoom(2.2)
	_snap_camera()
	await get_tree().create_timer(1.0).timeout
	await _snap(snap_name)
	_set_zoom(1.0)


func _set_zoom(z: float) -> void:
	var cam := _main.player.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.zoom = Vector2.ONE * z


func _snap_camera() -> void:
	var cam := _main.player.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.reset_smoothing()


func _snap(snap_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://screenshots/%s.png" % snap_name)
	print("saved ", snap_name)
