extends Node
## Скриншоты после замены моделей домов и мебели (2026-12-06): деревня
## целиком, крупные планы домов Марты (house_2, дверь слева) и Анны
## (house_4, дверь справа), рыночный ряд с прилавком counter и все 5
## интерьеров жителей с новой мебелью и кроватями на (1,2).
## Запуск: xvfb-run -a godot --path . res://tools/screenshot10.tscn

var _main: Node


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(1.0).timeout
	_main.start_new_game()
	await get_tree().create_timer(0.4).timeout

	# --- Деревня целиком ---
	_main.load_zone("village", Vector2i(48, 36))
	await get_tree().create_timer(0.6).timeout
	_set_zoom(0.27)
	_snap_camera()
	await get_tree().create_timer(2.8).timeout
	await _snap("66_zone_village")
	_set_zoom(1.0)

	# --- Крупные планы в деревне ---
	await _shoot_closeup(Vector2i(82, 30), 1.6, "67_house_marta")
	await _shoot_closeup(Vector2i(62, 51), 1.6, "68_house_anna")
	await _shoot_closeup(Vector2i(70, 19), 1.6, "69_market_counter")

	# --- Интерьеры жителей ---
	await _shoot_interior("marta_house", "70_interior_marta")
	await _shoot_interior("tom_house", "71_interior_tom")
	await _shoot_interior("anna_house", "72_interior_anna")
	await _shoot_interior("oleg_house", "73_interior_oleg")
	await _shoot_interior("boris_house", "74_interior_boris")

	print("screenshots10 done")
	get_tree().quit(0)


func _shoot_closeup(cell: Vector2i, zoom: float, snap_name: String) -> void:
	_main.player.global_position = Vector2(cell) * 32.0 + Vector2(16, 16)
	_set_zoom(zoom)
	_snap_camera()
	await get_tree().create_timer(1.2).timeout
	await _snap(snap_name)
	_set_zoom(1.0)


func _shoot_interior(zone_id: String, snap_name: String) -> void:
	_main.load_zone(zone_id, Vector2i(5, 7))
	await get_tree().create_timer(0.6).timeout
	_main.player.global_position = Vector2(6, 5) * 32.0 + Vector2(16, 16)
	_set_zoom(1.9)
	_snap_camera()
	await get_tree().create_timer(2.8).timeout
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
