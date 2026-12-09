extends Node
## Скриншоты GUI «как у Марты» (2026-12-07): 173 — Алхимический стол,
## 174 — Верстак, 175 — Книга заклинаний, 176 — панель NPC (Том),
## 177 — Заточка, 178 — Профиль, 179 — экран инвентаря.
## Запуск ТОЛЬКО с настоящим рендером:
##   timeout 240 xvfb-run -a godot --path . res://tools/gui_screenshots.tscn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("GUI SCREENSHOTS DONE")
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
	var scr: Node = main.get("_inv_screen")
	if scr != null and scr.visible:
		scr.close()
	await _wait_sec(0.4)


func _run() -> void:
	TimeSystem.frozen = true
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	add_child(main)
	await _wait_sec(1.0)
	main.start_new_game()
	await _wait_sec(0.6)
	var hud: CanvasLayer = main.hud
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
	Inventory.add_item("iron_sword", 1)
	Inventory.add_item("health_potion", 2)
	main.set("gold", 5000)

	# 173 — Алхимический стол Антонио.
	main._open_home_station("home_alchemy")
	await _wait_sec(0.6)
	await _shot("res://screenshots/173_gui_alchemy.png")
	await _close_all(main)

	# 174 — Верстак Антонио.
	main._open_home_station("home_workbench")
	await _wait_sec(0.6)
	await _shot("res://screenshots/174_gui_workbench.png")
	await _close_all(main)

	# 175 — Книга заклинаний (три открытых заклинания).
	Events.spell_unlock_requested.emit("spark_bolt")
	Events.spell_unlock_requested.emit("seal_light")
	Events.spell_unlock_requested.emit("flame_arc")
	await _wait_sec(0.3)
	main._open_spellbook()
	await _wait_sec(0.6)
	await _shot("res://screenshots/175_gui_spellbook.png")
	await _close_all(main)

	# 176 — Панель NPC: плотник Том (торговля + скупка дерева/камня).
	var tom_line := "Дерево и камень — всё, что нужно плотнику."
	hud.open_npc_panel("Том", tom_line, func() -> Array: return main._resident_actions("tom"))
	await _wait_sec(0.6)
	await _shot("res://screenshots/176_gui_npc_tom.png")
	await _close_all(main)

	# 177 — Заточка у Олега.
	hud.open_enchant()
	await _wait_sec(0.6)
	await _shot("res://screenshots/177_gui_enchant.png")
	await _close_all(main)

	# 178 — Профиль Антонио.
	hud.open_profile()
	await _wait_sec(0.6)
	await _shot("res://screenshots/178_gui_profile.png")
	await _close_all(main)

	# 179 — Экран инвентаря с деталями предмета.
	main.open_inventory_screen()
	await _wait_sec(0.6)
	var scr: Node = main.get("_inv_screen")
	for cell in Array(scr.get("_cells")):
		(cell as Button).pressed.emit()
		await _wait(1)
		if String((scr.get("_card_title") as Label).text) != "":
			break
	await _wait_sec(0.3)
	await _shot("res://screenshots/179_gui_inventory.png")
