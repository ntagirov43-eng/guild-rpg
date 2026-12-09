extends Node
## Пересъёмка кадров из набора 8, где герой погиб от стаи сталкеров у
## центра Сумеречной рощи (экран смерти лёг на 4 кадра), плюс зал гильдии
## с запасом по зуму. Во время ожиданий HP героя подкручивается каждый
## физический кадр — только в этом инструменте, игра не тронута.
## Запуск: xvfb-run -a godot --path . res://tools/screenshot9.tscn

var _main: Node


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(1.0).timeout
	_main.start_new_game()
	await get_tree().create_timer(0.4).timeout

	# --- Зал гильдии целиком, зум с запасом ---
	_main.load_zone("guild_interior", Vector2i(8, 11))
	await _wait_alive(0.6)
	_main.player.global_position = Vector2(9, 7) * 32.0 + Vector2(16, 16)
	_set_zoom(1.2)
	_snap_camera()
	await _wait_alive(2.8)
	await _snap("52_interior_guild")
	_set_zoom(1.0)

	# --- Зоны, испорченные смертью героя ---
	await _shoot_zone("gloam_grove", "62_zone_gloam_grove")
	await _shoot_zone("mine", "63_zone_mine")
	await _shoot_zone("mine_depths", "64_zone_mine_depths")
	await _shoot_zone("abyss_rift", "65_zone_abyss_rift")

	print("screenshots9 done")
	get_tree().quit(0)


func _shoot_zone(zone_id: String, snap_name: String) -> void:
	_main.load_zone(zone_id, Vector2i(48, 36))
	await _wait_alive(0.6)
	_set_zoom(0.27)
	_snap_camera()
	await _wait_alive(2.8)
	await _snap(snap_name)
	_set_zoom(1.0)


## Ожидание с подкруткой HP: герой не должен умереть, пока висит кадр.
func _wait_alive(seconds: float) -> void:
	var frames := int(seconds * 60.0)
	for i in frames:
		await get_tree().physics_frame
		if _main.player:
			_main.player.hp = _main.player.max_hp
		_main.set_player_hp(_main.player_max_hp)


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
