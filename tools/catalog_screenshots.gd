extends Node
## Скриншоты захода каталог+яд+молитва (2026-12-07): 192 — яд на герое в шахте,
## 193 — глубинная жила, 194 — панель Тома с новыми рецептами, 195 — подарок
## Анне, 196 — молитва в деревне, 197 — фонари шахты.
## Запуск ТОЛЬКО с настоящим рендером:
##   timeout 240 xvfb-run -a godot --path . res://tools/catalog_screenshots.tscn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("CATALOG SCREENSHOTS DONE")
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

	# 192: яд на герое — шахта, HP тикает вниз от яда (монстры не бьют).
	main.load_zone("mine", Vector2i(48, 36))
	await _wait_sec(1.0)
	_protect(main)
	main.poison_system.apply_poison_to_hero(4.0, 30.0, 2, "скриншот")
	await _wait_sec(1.0)
	await _shot("res://screenshots/192_poison_hero_mine.png")
	main.poison_system.cure_hero(-1, &"shot")
	_protect(main)

	# 193: глубинная жила в mine_depths — герой рядом с жилой.
	main.load_zone("mine_depths", Vector2i(16, 16))
	await _wait_sec(1.0)
	_protect(main)
	var vein: Node2D = null
	for n in main.mine_overhaul._nodes:
		vein = n
		break
	if vein != null:
		(main.get("player") as Node2D).global_position = (vein as Node2D).global_position + Vector2(48, 32)
	await _wait_sec(1.0)
	await _shot("res://screenshots/193_deep_vein.png")

	# 194: панель Тома — новые рецепты верстака (дубовая дубина и др.).
	Inventory.add_item("wood", 20)
	Inventory.add_item("stone", 10)
	Inventory.add_item("ore_native_copper", 5)
	main.load_zone("village", Vector2i(74, 46))
	await _wait_sec(1.0)
	_protect(main)
	main._open_resident_window("tom")
	await _wait_sec(0.8)
	var win_tom: Node = main._ensure_station_window()
	win_tom._set_tab(1)
	await _wait_sec(0.5)
	await _scroll_to_text(win_tom, "Дубовая палица")
	await _shot("res://screenshots/194_craft_tom_panel.png")
	main._close_game_windows()
	main._ensure_station_window().close_window()

	# 195: панель Анны — кнопки подарков (лунный чай в сумке).
	Inventory.add_item("gift_moon_tea", 1)
	Inventory.add_item("gift_honey_pie", 1)
	main._open_resident_window("anna")
	await _wait_sec(0.8)
	var win_anna: Node = main._ensure_station_window()
	await _scroll_to_text(win_anna, "Вручить подарок")
	await _shot("res://screenshots/195_gift_anna_panel.png")
	main._close_game_windows()
	main._ensure_station_window().close_window()

	# 196: молитва в деревне — кнопка показывает прогресс.
	main.load_zone("village", Vector2i(26, 50))
	await _wait_sec(1.0)
	_protect(main)
	var prayer: Node = (main.get("player") as Node).get_node_or_null("Prayer")
	if prayer != null:
		prayer.prayer_time = 5.0
		prayer.set_cooldown_left(0.0)
		prayer.start_prayer()
	await _wait_sec(1.2)
	await _shot("res://screenshots/196_prayer_village.png")
	if prayer != null:
		prayer.cancel_prayer(&"shot")

	# 197: фонари шахты — герой у развилки с фонарём.
	main.load_zone("mine", Vector2i(47, 36))
	await _wait_sec(1.0)
	_protect(main)
	await _shot("res://screenshots/197_mine_lanterns.png")
