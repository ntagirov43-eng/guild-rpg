extends Node
## Пересъёмка 143: предупреждение о свете в mine_depth_3.
## Баннер зоны живёт 2.0 с, тост — 3.0 с (затухание в последние 0.6 с):
## кадр на 2.2 с после входа — баннера уже нет, тост ещё непрозрачный.
## Живой код игры не трогает.

var _main: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("RETAKE DONE")
	get_tree().quit(0)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _run() -> void:
	if FileAccess.file_exists("user://permadeath.lock"):
		DirAccess.remove_absolute("user://permadeath.lock")
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await _wait(1.2)
	_main.start_new_game()
	await _wait(0.6)
	_main.load_zone("mine_depth_3", Vector2i(47, 69))
	await _wait(2.2)
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://screenshots/143_ui_new_mine_warning.png")
	print("SHOT: 143_ui_new_mine_warning ", img.get_size())
