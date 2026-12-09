extends Node
## Крупный план кровати в доме Марты после сдвига bed_decor на (1,2):
## игрок на (3,3), зум 2.2 — кровать целиком в кадре, верх ниже стен.
## Запуск: xvfb-run -a godot --path . res://tools/bed_shot.tscn

var _main: Node


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(1.0).timeout
	_main.start_new_game()
	await get_tree().create_timer(0.4).timeout
	_main.load_zone("marta_house", Vector2i(5, 7))
	await get_tree().create_timer(0.6).timeout
	_main.player.global_position = Vector2(3, 3) * 32.0 + Vector2(16, 16)
	var cam := _main.player.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.zoom = Vector2.ONE * 2.2
		cam.reset_smoothing()
	await get_tree().create_timer(2.8).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://screenshots/75_bed_closeup.png")
	print("saved 75_bed_closeup")
	get_tree().quit(0)
