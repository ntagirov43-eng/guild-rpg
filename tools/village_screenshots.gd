extends Node
## Скриншоты перепланировки деревни (2026-12-07): 187 — площадь с фонтаном
## и прилавками, 188 — квартал гильдии и Бориса, 189 — юг (дом Антонио,
## Фёдор, Анна). Запуск ТОЛЬКО с настоящим рендером:
##   timeout 240 xvfb-run -a godot --path . res://tools/village_screenshots.tscn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("VILLAGE SCREENSHOTS DONE")
	get_tree().quit(0)


func _shot(path: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT: ", path, " ", img.get_size())


func _wait_sec(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _run() -> void:
	TimeSystem.frozen = true
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	add_child(main)
	await _wait_sec(1.0)
	main.start_new_game()
	await _wait_sec(0.8)
	# 187: площадь — герой у фонтана
	main.load_zone("village", Vector2i(48, 39))
	await _wait_sec(1.2)
	await _shot("res://screenshots/187_village_plaza.png")
	# 188: квартал гильдии и Бориса
	main.load_zone("village", Vector2i(30, 25))
	await _wait_sec(1.2)
	await _shot("res://screenshots/188_village_guild_quarter.png")
	# 189: юг — дом Антонио, Фёдор, Анна
	main.load_zone("village", Vector2i(40, 52))
	await _wait_sec(1.2)
	await _shot("res://screenshots/189_village_south.png")
