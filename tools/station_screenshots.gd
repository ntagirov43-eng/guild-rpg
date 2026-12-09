extends Node
## Скриншоты окна станций StationWindow (2026-12-07): 181 — Алхимический стол,
## 182 — Верстак, 183 — Книга заклинаний, 184 — панель жителя (Том).
## Запуск ТОЛЬКО с настоящим рендером:
##   timeout 240 xvfb-run -a godot --path . res://tools/station_screenshots.tscn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("STATION SCREENSHOTS DONE")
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


func _close_all(main: Node) -> void:
	var hud: CanvasLayer = main.hud
	if hud.is_panel_open():
		hud.close_panels()
	var win = main.get("_station_window")
	if win != null and win.is_open():
		win.close_window()
	await _wait_sec(0.4)


func _run() -> void:
	TimeSystem.frozen = true
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	add_child(main)
	await _wait_sec(1.0)
	main.start_new_game()
	await _wait_sec(0.6)
	# Запас сырья/золота, чтобы карточки были живыми, а не пустыми.
	Inventory.add_item("wood", 10)
	Inventory.add_item("stone", 6)
	Inventory.add_item("herb", 6)
	Inventory.add_item("berry", 6)
	Inventory.add_item("crystal", 4)
	Inventory.add_item("ore", 6)
	Inventory.add_item("gold_ore", 4)
	Inventory.add_item("leather", 4)
	Inventory.add_item("crawler_gland", 3)
	Inventory.add_item("hound_fang", 2)
	Inventory.add_item("stalker_claw", 1)
	Inventory.add_item("miner_lamp", 1)
	Inventory.add_item("health_potion", 2)
	main.set("gold", 5000)

	# 181 — Алхимический стол Антонио.
	main._open_station_window("home_alchemy")
	await _wait_sec(0.6)
	await _shot("res://screenshots/181_station_alchemy.png")
	await _close_all(main)

	# 182 — Верстак Антонио.
	main._open_station_window("home_workbench")
	await _wait_sec(0.6)
	await _shot("res://screenshots/182_station_workbench.png")
	await _close_all(main)

	# 183 — Книга заклинаний (три открытых заклинания).
	Events.spell_unlock_requested.emit("spark_bolt")
	Events.spell_unlock_requested.emit("seal_light")
	Events.spell_unlock_requested.emit("flame_arc")
	await _wait_sec(0.3)
	main._open_station_window("spellbook")
	await _wait_sec(0.6)
	await _shot("res://screenshots/183_station_spellbook.png")
	await _close_all(main)

	# 184 — Панель жителя: плотник Том (услуги + рецепты).
	main._open_resident_window("tom")
	await _wait_sec(0.6)
	await _shot("res://screenshots/184_station_resident_tom.png")
	await _close_all(main)
