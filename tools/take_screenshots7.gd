extends Node
## Скриншоты правок 2026-12-06: титул без подзаголовка, герой в деревне
## (с кнопкой «Спринт» в HUD), герой во время моргания.
## xvfb-run -a godot --path . res://tools/screenshot7.tscn

var _main: Node


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(1.0).timeout
	await _snap("41_title_no_subtitle")
	_main.start_new_game()
	await get_tree().create_timer(0.4).timeout
	_main.load_zone("village", Vector2i(24, 58)) # дорога у восточного портала: открытое место, герой виден
	await get_tree().create_timer(0.5).timeout
	_set_zoom(2.2)
	await get_tree().create_timer(3.5).timeout # приветствие погасло
	await _snap("42_hero_village")
	# Моргание: герой лицом вниз, таймер idle форсирован к порогу.
	var player = _main.player
	player._dir = "down"
	player._attack_anim_left = 0.0
	player._idle_time = 2.95
	player._next_blink_at = 3.0
	_set_zoom(3.0)
	for i in 7:
		await get_tree().physics_frame
	print("blink overlay visible: ", player.get_node_or_null("Visual/BlinkOverlay").visible)
	# Диагностика положения overlay: экранный rect полоски и ожидаемый
	# rect глаз (кадр idle-вниз: x 26..37, y 30..31 -> local (x-31.5, y-61.5)).
	var ov: Sprite2D = player.get_node("Visual/BlinkOverlay")
	var gt: Transform2D = ov.get_global_transform_with_canvas()
	print("overlay screen rect: ", gt * ov.get_rect())
	var p_screen: Vector2 = get_viewport().get_canvas_transform() * player.global_position
	var zoom: float = _main.player.get_node("Camera").zoom.x
	var eye_top_left: Vector2 = p_screen + Vector2(26 - 31.5, 30 - 61.5) * zoom
	print("player screen pos: ", p_screen, " zoom: ", zoom)
	print("eyes screen rect: ", Rect2(eye_top_left, Vector2(12, 2) * zoom))
	await _snap("43_hero_blink")
	# Тот же кадр с открытыми глазами — для diff-проверки положения overlay.
	player._blink_left = 0.0
	player._idle_time = 0.0
	await get_tree().physics_frame
	await _snap("44_hero_eyes_open")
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
