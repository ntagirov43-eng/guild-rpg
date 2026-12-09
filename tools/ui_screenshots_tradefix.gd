extends Node
## Пересъёмка после фикса продажи и тоста: 148 — вкладка продажи у Олега
## (одна строка мифрилового меча, +834), 149 — предупреждение о свете
## в mine_depth_3 целиком. Тот же фикстур, что у кадров 146/147.
## Запуск: timeout 600 xvfb-run -a godot --path . res://tools/ui_screenshots_tradefix.tscn

var _main: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("UI TRADEFIX SCREENSHOTS DONE")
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


func _run() -> void:
	if FileAccess.file_exists("user://permadeath.lock"):
		DirAccess.remove_absolute("user://permadeath.lock")
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await _wait(1.2)
	_main.start_new_game()
	await _wait(0.6)
	_keep_alive()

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
		" SELL: ", Merchants.get_sell_price(&"mithril_sword"))

	# 148 — вкладка продажи у Олега: одна строка меча, цена +834.
	_main.load_zone("village", Vector2i(47, 21))
	await _wait(2.0)
	_main.open_trade_window("oleg")
	await _wait(0.9)
	var tw = _main.get("_trade_window")
	tw.call("_select_tab", 1)
	await _wait(0.7)
	await _shot("148_ui_trade_sell_fixed")
	tw.close()
	await _wait(0.4)

	# 149 — вход в mine_depth_3 без света: предупреждение целиком.
	_main.load_zone("mine_depth_3", Vector2i(47, 69))
	await _wait(0.7)
	await _shot("149_ui_mine_warning_fixed")
