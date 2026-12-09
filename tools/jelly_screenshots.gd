extends Node
## Скриншоты захода глянцевых кнопок (2026-12-07): 198 — глянцевые
## кнопки «Сделать» в панели Тома, 199 — плашка статусов при
## отравлении в шахте, 200 — подпись «Вход: дом Антонио» целиком.
## Запуск ТОЛЬКО с настоящим рендером:
##   timeout 240 xvfb-run -a godot --path . res://tools/jelly_screenshots.tscn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("JELLY SCREENSHOTS DONE")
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


func _find_with_text(root: Node, needle: String) -> Control:
	# Рекурсивный поиск первого контрола с текстом needle.
	for child in root.get_children():
		if child is Label or child is Button:
			if needle in String(child.get("text")):
				return child as Control
		var found: Control = _find_with_text(child, needle)
		if found != null:
			return found
	return null


func _scroll_to_text(win: Node, needle: String) -> void:
	var target: Control = _find_with_text(win, needle)
	var scroll: ScrollContainer = win.get("_scroll") as ScrollContainer
	if target != null and scroll != null:
		scroll.ensure_control_visible(target)
		await get_tree().process_frame
		await get_tree().process_frame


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

	# 198: глянцевые кнопки в панели Тома (вкладка рецептов).
	Inventory.add_item("wood", 20)
	Inventory.add_item("stone", 10)
	main.load_zone("village", Vector2i(74, 46))
	await _wait_sec(1.0)
	_protect(main)
	main._open_resident_window("tom")
	await _wait_sec(0.8)
	var win_tom: Node = main._ensure_station_window()
	win_tom._set_tab(1)
	await _wait_sec(0.5)
	await _scroll_to_text(win_tom, "Дубовая палица")
	await _wait_sec(0.5)
	await _shot("res://screenshots/198_glossy_craft_buttons.png")
	main._close_game_windows()
	main._ensure_station_window().close_window()

	# 199: плашка статусов — яд на герое в шахте, плашка под карточкой.
	main.load_zone("mine", Vector2i(48, 36))
	await _wait_sec(1.0)
	_protect(main)
	main.poison_system.apply_poison_to_hero(4.0, 30.0, 2, "скриншот")
	await _wait_sec(1.0)
	await _shot("res://screenshots/199_status_pill_poison.png")
	main.poison_system.cure_hero(-1, &"shot")
	_protect(main)

	# 200: подпись двери дома героя целиком (были только «В» и «о»).
	main.load_zone("village", Vector2i(26, 50))
	await _wait_sec(1.0)
	_protect(main)
	await _shot("res://screenshots/200_door_label_hero_house.png")
