extends Node
## Скриншоты ИНТЕГРАЦИОННОГО прохода настоящим рендером (Xvfb): титул,
## деревня и NPC на листах Ninja Adventure, лес гончих, шахта с големом,
## Разлом со Жнецом ×3 и аурой, новый экран инвентаря, меню паузы GamePause.
## Кадр 29 — изолированная проверка масштаба Жнеца на площади деревни.
## xvfb-run -a godot --path . res://tools/screenshot2.tscn

var _main: Node


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(1.0).timeout
	await _snap("22_title_ninja")
	_main.start_new_game()
	await get_tree().create_timer(0.4).timeout

	# --- Деревня: герой + жители рядом (настоящие узлы NPC) ---
	_main.load_zone("village", Vector2i(31, 24))
	await get_tree().create_timer(0.5).timeout
	var player = _main.player
	_stage_npc("trader", player.global_position + Vector2(-120, 0))
	_stage_npc("villager", player.global_position + Vector2(120, 0))
	_stage_npc("villager_a", player.global_position + Vector2(-95, 58))
	_stage_npc("villager_b", player.global_position + Vector2(95, 58))
	_stage_npc("villager_c", player.global_position + Vector2(0, 66))
	_set_zoom(2.0)
	await get_tree().create_timer(1.2).timeout
	await _snap("23_village_ninja")
	_set_zoom(1.0)

	# --- Лес: гончие биома и делянка древесины ---
	_main.load_zone("forest", Vector2i(11, 8))
	await get_tree().create_timer(0.6).timeout
	_set_zoom(1.6)
	await get_tree().create_timer(0.4).timeout
	await _snap("24_forest_hounds")
	_set_zoom(1.0)

	# --- Шахта: кристальный голем у друзы ---
	_main.load_zone("mine", Vector2i(10, 13))
	await get_tree().create_timer(0.6).timeout
	_set_zoom(1.6)
	await get_tree().create_timer(0.4).timeout
	await _snap("25_mine_golem")
	_set_zoom(1.0)

	# --- Разлом Бездны: ближайший Жнец, герой цел ---
	_main.load_zone("abyss_rift", Vector2i(48, 23))
	await get_tree().create_timer(0.6).timeout
	var reaver: Node = null
	var best := 1e9
	for m in get_tree().get_nodes_in_group("monsters"):
		if String(m.get("monster_id")) == "abyss_reaver":
			var d: float = m.global_position.distance_to(_main.player.global_position)
			if d < best:
				best = d
				reaver = m
	if reaver:
		_main.player.global_position = reaver.global_position + Vector2(-40, 120)
	_main.set_player_hp(_main.player_max_hp)
	_set_zoom(1.6)
	await get_tree().create_timer(0.25).timeout
	_main.set_player_hp(_main.player_max_hp)
	await _snap("26_rift_reaver")
	_set_zoom(1.0)

	# --- Новый экран инвентаря: кукла, сетка, карточка инструмента ---
	_main.load_zone("village", Vector2i(31, 24))
	Inventory.add_item("wood", 14)
	Inventory.add_item("stone", 6)
	Inventory.add_item("herb", 3)
	Inventory.add_item("berry", 5)
	Inventory.add_item("leather", 2)
	Inventory.add_item("tool_axe")
	Inventory.add_item("pickaxe_wood")
	Inventory.add_item("health_potion", 2)
	_main.hud.refresh()
	await get_tree().create_timer(0.4).timeout
	_main.open_inventory_screen()
	await get_tree().create_timer(0.6).timeout
	if _main._inv_screen:
		_main._inv_screen._select("pickaxe_wood")
	await get_tree().create_timer(0.3).timeout
	await _snap("27_inventory_new")
	if _main._inv_screen:
		_main._inv_screen.close()
	await get_tree().create_timer(0.3).timeout

	# --- Меню паузы GamePause ---
	GamePause.open_menu()
	await get_tree().create_timer(0.6).timeout
	await _snap("28_pause_menu")
	GamePause.close_menu()
	print("SCREENSHOTS2 DONE")
	get_tree().quit(0)


func _stage_npc(action_id: String, pos: Vector2) -> void:
	for n in get_tree().get_nodes_in_group("interactables"):
		if n.get("action_id") == action_id:
			n.global_position = pos
			return


func _set_zoom(z: float) -> void:
	var cam := _main.player.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.zoom = Vector2.ONE * z


func _snap(snap_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://screenshots/%s.png" % snap_name)
	print("saved ", snap_name)
