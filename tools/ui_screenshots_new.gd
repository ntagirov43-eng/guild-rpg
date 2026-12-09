extends Node
## Скриншоты новых исправлений аудита (part 2): топор Фёдора в story_01,
## предупреждение о свете в mine_depth_3, исправленные описания древа
## (h_u6_panacea, h_c1_shield_hand), торговля у Олега с клампом скидки.
## Запуск: timeout 600 xvfb-run -a godot --path . res://tools/ui_screenshots_new.tscn
## Живой код игры не трогает: только вызывает публичные методы и ставит
## тестовое состояние (золото/ранг/навыки/предметы) через штатные API.

var _main: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("UI NEW SCREENSHOTS DONE")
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


## Допечатать диалог до строки n (строка 1 уже печатается):
## каждый шаг — допечатать текущую или перейти к следующей.
func _advance_to_line(n: int) -> void:
	var hud = _main.get("hud")
	for i in range((n - 1) * 2 + 1):
		hud.advance_dialogue()
		await _wait(0.08)
	await _wait(0.4)


func _run() -> void:
	if FileAccess.file_exists("user://permadeath.lock"):
		DirAccess.remove_absolute("user://permadeath.lock")
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await _wait(1.2)
	_main.start_new_game()
	await _wait(0.6)
	_keep_alive()

	# Тестовое состояние: золото 5000, ранг B (мифрил у Олега открыт),
	# навыки древа: макс. скидка/выкуп + исправленные h_c1_shield_hand
	# и h_u6_panacea; мифриловый меч в сумке для вкладки продажи.
	_main.set("gold", 5000)
	_main.guild_system.load_data({"guild_points": 1500, "current_day": 1, "active_quests": {}})
	SkillTree.load_data({"available_sp": 20, "highest_level_awarded": 18,
		"highest_rank_awarded": 4,
		"learned": ["h_c1_shield_hand", "h_u6_panacea",
			"i_u1_haggle_sell", "i_u2_haggle_buy", "i_u3_trade_quota",
			"i_u4_merchant_trust", "i_u5_guild_broker", "i_u5_master_craft",
			"i_u6_tycoon", "h_u4_pilgrim_pace", "h_u6_hero_oskolye"]})
	SkillTree.sync_progression(18, 4, true)
	Inventory.add_item("mithril_sword", 1)
	print("BUY PRICE mithril: ", Merchants.get_buy_price(&"mithril_sword"),
		" SELL: ", Merchants.get_sell_price(&"mithril_sword"),
		" rank: ", int(_main.guild_system.current_rank))
	print("AXE BEFORE: ", Inventory.get_count("tool_axe"))

	var hud = _main.get("hud")

	# 141 — story_01, 5-я строка: Фёдор отдаёт топор отца.
	_main.load_zone("village", Vector2i(47, 21))
	await _wait(2.0)
	_main.talk_to_npc("elder")
	await _wait(0.5)
	await _advance_to_line(5)
	await _shot("141_ui_new_story01_axe_line")

	# Закрыть диалог: задание стартует, топор падает в сумку.
	hud.advance_dialogue()
	await _wait(0.6)
	print("AXE AFTER: ", Inventory.get_count("tool_axe"))
	# 142 — инвентарь: tool_axe в сумке с описанием.
	_main.open_inventory_screen()
	await _wait(0.9)
	_main.get("_inv_screen").call("_select", "tool_axe")
	await _wait(0.6)
	await _shot("142_ui_new_story01_axe_got")
	_main.get("_inv_screen").close()
	await _wait(0.4)

	# 143 — предупреждение о свете при входе в mine_depth_3 без света:
	# в сумке нет torch_resin/lantern_miner/elixir_deepsight, баффов нет.
	_main.load_zone("mine_depth_3", Vector2i(47, 69))
	await _wait(0.7)
	await _shot("143_ui_new_mine_warning")

	# 144/145 — древо, ветка Святости: описания исправленных навыков.
	_main.load_zone("village", Vector2i(47, 21))
	await _wait(1.5)
	Events.menu_toggle_requested.emit()
	await _wait(0.9)
	var menu = _main.get("_rpg_menu")
	menu.open_menu("skill_tree")
	await _wait(0.6)
	menu.set("_tree_branch", &"holiness")
	menu.set("_selected_skill_id", &"h_u6_panacea")
	menu.call("_refresh_all")
	await _wait(0.8)
	await _shot("144_ui_new_tree_panacea")
	menu.set("_selected_skill_id", &"h_c1_shield_hand")
	menu.call("_refresh_all")
	await _wait(0.8)
	await _shot("145_ui_new_tree_shield")
	menu.close_menu()
	await _wait(0.5)

	# 146 — торговля у Олега, вкладка покупки: мифрил со скидкой (кламп 0.25).
	_main.open_trade_window("oleg")
	await _wait(0.9)
	var tw = _main.get("_trade_window")
	var sc = tw.get("_scroll")
	if sc != null:
		sc.scroll_vertical = 10000
	await _wait(0.4)
	await _shot("146_ui_new_trade_oleg_buy")
	# 147 — вкладка продажи: тот же меч, выкуп дешевле покупки.
	tw.call("_select_tab", 1)
	await _wait(0.7)
	await _shot("147_ui_new_trade_oleg_sell")
	tw.close()
	await _wait(0.4)
