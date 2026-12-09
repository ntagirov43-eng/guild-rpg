extends Node
## Скриншоты наполнения карты (2026-12-08, за координатора map-fill):
## 214 — деревня Осколье, 215 — Тихая дубрава, 216 — Охотничьи угодья,
## 217 — Пепельные пустоши, 218 — Золотое дно (5-й уровень шахты),
## 219 — площадь Каменного Брода. По образцу tools/expansion_screenshots.gd.
## Запуск ТОЛЬКО с настоящим рендером:
##   timeout 240 xvfb-run -a godot --path . res://tools/mapfill_screenshots.tscn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("MAPFILL SCREENSHOTS DONE")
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

	# 214: деревня Осколье — площадь, фонтан, дома, новый декор.
	main.load_zone("village", Vector2i(48, 36))
	await _wait_sec(1.0)
	_protect(main)
	await _shot("res://screenshots/214_village.png")

	# 215: Тихая дубрава — дорога, Сильвия, лесной декор.
	main.load_zone("forest_2", Vector2i(48, 40))
	await _wait_sec(1.0)
	_protect(main)
	await _shot("res://screenshots/215_forest_2.png")

	# 216: Охотничьи угодья — Луна, гончие, лесной декор.
	main.load_zone("hound_forest", Vector2i(24, 30))
	await _wait_sec(1.0)
	_protect(main)
	await _shot("res://screenshots/216_hound_forest.png")

	# 217: Пепельные пустоши — ползуны, пепельный декор.
	main.load_zone("ash_wastes", Vector2i(48, 36))
	await _wait_sec(1.0)
	_protect(main)
	await _shot("res://screenshots/217_ash_wastes.png")

	# 218: Золотое дно — 5-й уровень шахты, жуткие шахтёры, жилы.
	main.load_zone("mine_depth_5", Vector2i(48, 36))
	await _wait_sec(1.0)
	_protect(main)
	await _shot("res://screenshots/218_mine_depth_5.png")

	# 219: площадь Каменного Брода — фонтан, доска заданий, прилавки.
	main.load_zone("stoneford_village", Vector2i(48, 40))
	await _wait_sec(1.0)
	_protect(main)
	await _shot("res://screenshots/219_stoneford.png")
