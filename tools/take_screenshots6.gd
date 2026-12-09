extends Node
## Скриншот интерьера после встройки этапа 1 домов жителей (слияние с
## служебными записями door_exit / npc_post_*): дом Анны целиком.
## Запуск: xvfb-run -a godot --path . res://tools/screenshot6.tscn

var _main: Node


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(1.0).timeout
	_main.start_new_game()
	await get_tree().create_timer(0.4).timeout

	# --- Дом Анны: герой на спавне (5,7), виден весь интерьер 12x10 ---
	_main.load_zone("anna_house", Vector2i(5, 7))
	await get_tree().create_timer(0.6).timeout
	await get_tree().create_timer(3.2).timeout # плашка зоны успевает исчезнуть
	await _snap("40_anna_house_interior")

	print("screenshots6 done")
	get_tree().quit(0)


func _snap(snap_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://screenshots/%s.png" % snap_name)
	print("saved ", snap_name)
