extends Node
## Скриншоты глянцевого HUD (2026-12-07): 185 — деревня днём с глянцем,
## 186 — глянцевый HUD + открытый инвентарь.
## Запуск ТОЛЬКО с настоящим рендером:
##   timeout 240 xvfb-run -a godot --path . res://tools/glossy_screenshots.tscn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("GLOSSY SCREENSHOTS DONE")
	get_tree().quit(0)


func _shot(path: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT: ", path, " ", img.get_size())


func _wait_sec(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	TimeSystem.frozen = true
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	add_child(main)
	await _wait_sec(1.0)
	main.start_new_game()
	await _wait_sec(0.8)
	Inventory.add_item("wood", 10)
	Inventory.add_item("herb", 6)
	Inventory.add_item("berry", 6)
	main.set("gold", 350)
	await _wait_sec(0.5)
	await _shot("res://screenshots/185_glossy_village.png")
	main.open_inventory_screen()
	await _wait_sec(0.8)
	await _shot("res://screenshots/186_glossy_inventory.png")
