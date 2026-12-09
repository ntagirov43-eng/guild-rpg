extends Node
## Скриншоты домов Олега, Тома и Анны после расстановки станций профессий
## (forge/anvil, workbench, cauldron/bookshelf): интерьер целиком, зум 1.9.
## Запуск: xvfb-run -a godot --path . res://tools/screenshot12.tscn

var _main: Node


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(1.0).timeout
	_main.start_new_game()
	await get_tree().create_timer(0.4).timeout

	await _shoot_interior("tom_house", "80_interior_tom_stations")
	await _shoot_interior("anna_house", "81_interior_anna_stations")

	print("screenshots12 done")
	get_tree().quit(0)


func _shoot_interior(zone_id: String, snap_name: String) -> void:
	_main.load_zone(zone_id, Vector2i(5, 7))
	await get_tree().create_timer(0.6).timeout
	_main.player.global_position = Vector2(6, 4) * 32.0 + Vector2(16, 16)
	_set_zoom(1.6)
	_snap_camera()
	await get_tree().create_timer(2.8).timeout # плашка зоны успевает исчезнуть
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
