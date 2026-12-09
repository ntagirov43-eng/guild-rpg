extends Node
## Полный набор скриншотов интерфейса: титул, HUD, диалоги жителей,
## торговля, доска, инвентарь, меню VX Ace (все разделы), крафт, заточка,
## домашние станции, книга заклинаний, сон, пауза, интерьеры и дальние зоны.
## Запуск: timeout 600 xvfb-run -a godot --path . res://tools/ui_screenshots.tscn
## Живой код игры не трогает: только вызывает публичные методы и ставит
## тестовое состояние (золото/предметы/навыки) через штатные API.

var _main: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("UI SCREENSHOTS DONE")
	get_tree().quit(0)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://screenshots/%s.png" % name)
	print("SHOT: ", name, " ", img.get_size())


func _keep_alive() -> void:
	while is_inside_tree():
		if _main and _main.get("player") != null:
			_main.set_player_hp(_main.player_max_hp)
		await get_tree().create_timer(0.25).timeout


## Сюжетный диалог: показать, допечатать строку, снять кадр.
func _story_shot(quest_id: String, shot_name: String) -> void:
	var hud = _main.get("hud")
	hud.show_story_dialogue(StoryQuests.get_dialogue(quest_id, "intro"), Callable())
	await _wait(0.5)
	hud.advance_dialogue() # допечатать строку целиком
	await _wait(0.4)
	await _shot(shot_name)


func _close_dialogue() -> void:
	var hud = _main.get("hud")
	hud.close_panels(true)
	await _wait(0.4)


func _run() -> void:
	if FileAccess.file_exists("user://permadeath.lock"):
		DirAccess.remove_absolute("user://permadeath.lock")
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await _wait(1.2)

	# 102 — титульный экран при запуске.
	await _shot("102_ui_title")

	_main.start_new_game()
	await _wait(0.6)
	_keep_alive()

	# --- тестовое состояние: золото, предметы, навыки, заклинания, задания
	_main.set("gold", 5000)
	for pair in [["wood", 12], ["berry", 9], ["stone", 8], ["herb", 6],
			["ore", 5], ["leather", 4], ["crystal", 3], ["gold_ore", 2],
			["health_potion", 2], ["greater_potion", 1], ["iron_sword", 1],
			["wooden_shield", 1], ["iron_helmet", 1], ["pickaxe_iron", 1],
			["skinning_knife", 1], ["hound_fang", 2]]:
		Inventory.add_item(String(pair[0]), int(pair[1]))
	SkillTree.load_data({"available_sp": 14, "highest_level_awarded": 10,
		"highest_rank_awarded": 2,
		"learned": ["m_u1_light_rad", "m_u2_light_dur", "m_u3_dig_glow",
			"m_c1_spark", "h_c1_vitality"]})
	SkillTree.sync_progression(10, 2, true)
	Spells.load_data({"unlocked": ["spark_bolt", "seal_light", "flame_arc"],
		"slots": ["spark_bolt", "seal_light", ""]})
	_main.accept_quest("f_supplies")
	_main.accept_quest("f_hunt")
	TimeSystem.load_data({"day": 1, "hour": 10, "minute": 0})

	# 103 — HUD в деревне днём.
	_main.load_zone("village", Vector2i(47, 21))
	await _wait(2.5)
	await _shot("103_ui_hud_village")

	var hud = _main.get("hud")

	# --- диалоги: Фёдор по-настоящему (story_01), стр. 1 и 2
	_main.talk_to_npc("elder")
	await _wait(0.5)
	hud.advance_dialogue()
	await _wait(0.4)
	await _shot("104_ui_dialog_elder_p1")
	hud.advance_dialogue() # следующая реплика
	await _wait(0.5)
	hud.advance_dialogue() # допечатать
	await _wait(0.4)
	await _shot("105_ui_dialog_elder_p2")
	await _close_dialogue()

	# Эдвард (story_02), стр. 1 и 2
	await _story_shot("story_02", "106_ui_dialog_edward_p1")
	hud.advance_dialogue()
	await _wait(0.5)
	hud.advance_dialogue()
	await _wait(0.4)
	await _shot("107_ui_dialog_edward_p2")
	await _close_dialogue()

	# Марта (story_03), Том (story_06), Анна (story_07), Олег (story_05)
	await _story_shot("story_03", "108_ui_dialog_marta")
	await _close_dialogue()
	await _story_shot("story_06", "109_ui_dialog_tom")
	await _close_dialogue()
	await _story_shot("story_07", "110_ui_dialog_anna")
	await _close_dialogue()
	await _story_shot("story_05", "111_ui_dialog_oleg")
	await _close_dialogue()

	# Борис — сюжетного диалога нет: его экран разговора (панель жителя).
	_main.open_resident_panel("boris")
	await _wait(0.8)
	await _shot("112_ui_dialog_boris_panel")
	hud.close_panels()
	await _wait(0.4)

	# Панель Эдварда: скупка, фонд гильдии, обновление доски.
	_main.open_resident_panel("edward")
	await _wait(0.8)
	await _shot("113_ui_panel_edward")
	hud.close_panels()
	await _wait(0.4)

	# --- торговля: Марта (ресурсы), Олег (оружие), Анна (расходники), продажа
	_main.open_trade_window("marta")
	await _wait(0.9)
	await _shot("114_ui_trade_marta_buy")
	_main.get("_trade_window").call("_select_tab", 1)
	await _wait(0.7)
	await _shot("117_ui_trade_sell")
	_main.get("_trade_window").close()
	await _wait(0.4)
	_main.open_trade_window("oleg")
	await _wait(0.9)
	await _shot("115_ui_trade_oleg_buy")
	_main.get("_trade_window").close()
	await _wait(0.4)
	_main.open_trade_window("anna")
	await _wait(0.9)
	await _shot("116_ui_trade_anna_buy")
	_main.get("_trade_window").close()
	await _wait(0.4)

	# --- доска заданий
	_main.open_quest_board()
	await _wait(0.9)
	await _shot("118_ui_quest_board")
	_main.get("_quest_board").close()
	await _wait(0.4)

	# --- инвентарь с выбранным предметом (описание)
	_main.open_inventory_screen()
	await _wait(0.9)
	_main.get("_inv_screen").call("_select", "iron_sword")
	await _wait(0.6)
	await _shot("119_ui_inventory")
	_main.get("_inv_screen").close()
	await _wait(0.4)

	# --- меню VX Ace: все 8 разделов
	Events.menu_toggle_requested.emit()
	await _wait(0.9)
	await _shot("120_ui_menu_overview")
	var menu = _main.get("_rpg_menu")
	for pair in [["items", "121_ui_menu_items"], ["skills", "122_ui_menu_skills"],
			["equip", "123_ui_menu_equip"], ["status", "124_ui_menu_status"],
			["skill_tree", "125_ui_menu_skill_tree"],
			["quests", "126_ui_menu_quests"],
			["settings", "127_ui_menu_settings"]]:
		menu.open_menu(StringName(pair[0]))
		await _wait(0.8)
		await _shot(String(pair[1]))
	menu.close_menu()
	await _wait(0.5)

	# --- крафт: панели жителей со станциями (верстак/алхимия/кузница)
	_main.open_resident_panel("tom")
	await _wait(0.8)
	await _shot("128_ui_craft_tom_panel")
	hud.close_panels()
	await _wait(0.4)
	_main.set_player_hp(40) # чтобы кнопка лечения Анны была активна и с ценой
	_main.open_resident_panel("anna")
	await _wait(0.8)
	await _shot("129_ui_craft_anna_panel")
	hud.close_panels()
	await _wait(0.4)
	_main.set_player_hp(_main.player_max_hp)
	_main.open_resident_panel("oleg")
	await _wait(0.8)
	await _shot("130_ui_craft_oleg_panel")
	hud.close_panels()
	await _wait(0.4)

	# --- заточка у Олега
	hud.open_enchant()
	await _wait(0.8)
	await _shot("131_ui_enchant_oleg")
	hud.close_panels()
	await _wait(0.4)

	# --- дом Антонио: станции и книга заклинаний
	_main.load_zone("house_interior", Vector2i(5, 7))
	await _wait(1.8)
	_main.call("_open_home_station", "home_workbench")
	await _wait(0.8)
	await _shot("132_ui_home_workbench")
	hud.close_panels()
	await _wait(0.4)
	_main.call("_open_home_station", "home_alchemy")
	await _wait(0.8)
	await _shot("133_ui_home_alchemy")
	hud.close_panels()
	await _wait(0.4)
	_main.call("_open_spellbook")
	await _wait(0.8)
	await _shot("134_ui_spellbook")
	hud.close_panels()
	await _wait(0.4)

	# --- сон: подтверждение/итог сна у кровати дома
	_main.call("_rest_at_bed")
	await _wait(0.9)
	await _shot("135_ui_sleep_dialog")
	hud.close_panels(true)
	await _wait(0.4)

	# --- пауза (GamePause)
	GamePause.open_menu()
	await _wait(0.8)
	await _shot("136_ui_pause_menu")
	GamePause.close_menu()
	await _wait(0.4)

	# --- карты: зал гильдии, дом старосты, разлом, золотое дно
	_main.load_zone("guild_interior", Vector2i(8, 7))
	await _wait(2.0)
	await _shot("137_ui_map_guild_interior")
	_main.load_zone("elder_house", Vector2i(5, 7))
	await _wait(2.0)
	await _shot("138_ui_map_elder_house")
	TimeSystem.load_data({"day": 1, "hour": 12, "minute": 0})
	_main.load_zone("abyss_rift", Vector2i(60, 30))
	await _wait(2.0)
	await _shot("139_ui_map_abyss_rift")
	_main.load_zone("mine_depth_5", Vector2i(47, 69))
	await _wait(2.0)
	await _shot("140_ui_map_mine_depth_5")
