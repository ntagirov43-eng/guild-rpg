extends Node
## Прогон главной сцены 90 с: новая игра, деревня, без действий.
## Ожидание: 0 SCRIPT ERROR за 90 с. Запуск с настоящим рендером:
##   timeout 150 xvfb-run -a godot --path . res://tests/main_soak.tscn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("SOAK DONE")
	get_tree().quit(0)


func _run() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	add_child(main)
	await get_tree().create_timer(1.0).timeout
	main.start_new_game()
	await get_tree().create_timer(90.0).timeout
	main.queue_free()
