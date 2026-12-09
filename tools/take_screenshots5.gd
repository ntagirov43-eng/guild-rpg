extends Node
## Скриншот после замены забора на штакетник (fence_new.png, CC0 .bee):
## крупный план горизонтального пролёта в деревне (y=22, столбы 12 и 29).
## Запуск: xvfb-run -a godot --path . res://tools/screenshot5.tscn

var _main: Node


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(1.0).timeout
	_main.start_new_game()
	await get_tree().create_timer(0.4).timeout

	# --- Деревня, герой под пролётом забора y=22: видны fence_h и оба
	# fence_post по краям пролёта ---
	_main.load_zone("village", Vector2i(21, 24))
	await get_tree().create_timer(0.6).timeout
	await get_tree().create_timer(3.2).timeout # плашка зоны успевает исчезнуть
	await _snap("38_village_new_fence")

	print("screenshots5 done")
	get_tree().quit(0)


func _snap(snap_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://screenshots/%s.png" % snap_name)
	print("saved ", snap_name)
