extends Node
## Скриншоты расширения мира (10 зон, 2026-12-07): 201 — площадь Каменного
## Брода, 202 — Волчья чаща, 203 — Кристальные шпили, 204 — коридор Разлома,
## 205 — постоялый двор «У брода».
## Запуск ТОЛЬКО с настоящим рендером:
##   timeout 240 xvfb-run -a godot --path . res://tools/expansion_screenshots.tscn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("EXPANSION SCREENSHOTS DONE")
	get_tree().quit(0)


func _shot(path: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT: ", path, " ", img.get_size())


func _wait_sec(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _protect(main: Node) -> void:
	# Герой не должен умереть между кадрами: полное HP + неуязвимость.
	main.set_player_hp(int(main.get("player_max_hp")))
	var player: Node = main.get("player") as Node
	if player != null:
		var combat: Variant = player.get("_combat")
		if combat != null and combat.has_method("grant_invuln"):
			combat.grant_invuln(120.0)


func _run() -> void:
	TimeSystem.frozen = true
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	add_child(main)
	await _wait_sec(1.0)
	main.start_new_game()
	await _wait_sec(0.5)
	TimeSystem.load_data({"day": 1, "hour": 10, "minute": 0})
	await _wait_sec(2.0)
	_protect(main)

	# 201: площадь Каменного Брода — фонтан, доска заданий, прилавки.
	main.load_zone("stoneford_village", Vector2i(48, 40))
	await _wait_sec(1.0)
	_protect(main)
	await _shot("res://screenshots/201_stoneford_plaza.png")

	# 202: Волчья чаща — хвойный бор и гончие на севере.
	main.load_zone("west_thicket", Vector2i(48, 35))
	await _wait_sec(1.0)
	_protect(main)
	await _shot("res://screenshots/202_west_thicket.png")

	# 203: Кристальные шпили — обелиски и големы.
	main.load_zone("east_spire", Vector2i(48, 35))
	await _wait_sec(1.0)
	_protect(main)
	await _shot("res://screenshots/203_east_spire.png")

	# 204: коридор Разлома — герой в проходе (81..95, 34..36), портал на восток.
	main.load_zone("abyss_rift", Vector2i(88, 35))
	await _wait_sec(1.0)
	_protect(main)
	await _shot("res://screenshots/204_abyss_corridor.png")

	# 205: постоялый двор «У брода» — кровать, столы, звёздное небо интерьера.
	main.load_zone("stoneford_inn_interior", Vector2i(8, 11))
	await _wait_sec(1.0)
	_protect(main)
	await _shot("res://screenshots/205_stoneford_inn.png")
