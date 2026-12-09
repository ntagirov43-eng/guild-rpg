extends Node
## Скриншоты всех интерьеров целиком и всех открытых зон целиком одним
## кадром (запрос пользователя 2026-12-06): 7 интерьеров + 7 зон 96x72.
## Запуск: xvfb-run -a godot --path . res://tools/screenshot8.tscn
## Вьюпорт 1152x648: зона 3072x2304 влезает при zoom 0.27, дом 12x10
## (384x320) — при 1.9, зал гильдии 18x14 (576x448) — при 1.38.

var _main: Node


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(1.0).timeout
	_main.start_new_game()
	await get_tree().create_timer(0.4).timeout

	# --- Интерьеры: игрок в центре комнаты, зум под весь интерьер ---
	await _shoot_interior("guild_interior", Vector2i(8, 11), Vector2i(9, 7), 1.38, "52_interior_guild")
	await _shoot_interior("house_interior", Vector2i(5, 7), Vector2i(6, 5), 1.9, "53_interior_hero")
	await _shoot_interior("marta_house", Vector2i(5, 7), Vector2i(6, 5), 1.9, "54_interior_marta")
	await _shoot_interior("tom_house", Vector2i(5, 7), Vector2i(6, 5), 1.9, "55_interior_tom")
	await _shoot_interior("anna_house", Vector2i(5, 7), Vector2i(6, 5), 1.9, "56_interior_anna")
	await _shoot_interior("oleg_house", Vector2i(5, 7), Vector2i(6, 5), 1.9, "57_interior_oleg")
	await _shoot_interior("boris_house", Vector2i(5, 7), Vector2i(6, 5), 1.9, "58_interior_boris")

	# --- Открытые зоны целиком: спавн в центре зоны, зум 0.27 ---
	await _shoot_zone("village", "59_zone_village")
	await _shoot_zone("forest", "60_zone_forest")
	await _shoot_zone("ash_wastes", "61_zone_ash_wastes")
	await _shoot_zone("gloam_grove", "62_zone_gloam_grove")
	await _shoot_zone("mine", "63_zone_mine")
	await _shoot_zone("mine_depths", "64_zone_mine_depths")
	await _shoot_zone("abyss_rift", "65_zone_abyss_rift")

	print("screenshots8 done")
	get_tree().quit(0)


func _shoot_interior(zone_id: String, spawn: Vector2i, center: Vector2i, zoom: float, snap_name: String) -> void:
	_main.load_zone(zone_id, spawn)
	await get_tree().create_timer(0.6).timeout
	_main.player.global_position = Vector2(center) * 32.0 + Vector2(16, 16)
	_set_zoom(zoom)
	_snap_camera()
	await get_tree().create_timer(2.8).timeout # плашка зоны успевает исчезнуть
	await _snap(snap_name)
	_set_zoom(1.0)


func _shoot_zone(zone_id: String, snap_name: String) -> void:
	_main.load_zone(zone_id, Vector2i(48, 36))
	await get_tree().create_timer(0.6).timeout
	_set_zoom(0.27)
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
