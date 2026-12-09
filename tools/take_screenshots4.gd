extends Node
## Скриншоты после встройки новой раскладки DEPOSITS и оживления комнаты
## 69,4-77,11 в Разломе Бездны (мостик пола 69,12). Запуск:
## xvfb-run -a godot --path . res://tools/screenshot4.tscn

var _main: Node


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(1.0).timeout
	_main.start_new_game()
	await get_tree().create_timer(0.4).timeout

	# --- Широкий план Разлома: комната (69,4-77,11) вверху справа,
	# ближайший к ней кластер кристаллов (78,62-64) внизу справа ---
	_main.load_zone("abyss_rift", Vector2i(56, 36))
	await get_tree().create_timer(0.6).timeout
	_set_zoom(0.27)
	await get_tree().create_timer(3.2).timeout # плашка зоны успевает исчезнуть
	await _snap("36_rift_room_crystals")
	_set_zoom(1.0)

	# --- Крупный план: герой стоит на клетке-мостике (69,12),
	# сверху — вход в оживлённую комнату ---
	_main.load_zone("abyss_rift", Vector2i(69, 12))
	await get_tree().create_timer(0.6).timeout
	await _snap("37_rift_room_bridge")

	print("screenshots4 done")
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
