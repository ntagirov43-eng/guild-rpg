extends Node
## Проверка фиксов: 1) вкладка продажи — одна строка на предмет, цена =
## Merchants.get_sell_price, итог «Продать всё» сходится с суммой строк;
## 2) тост предупреждения в шахте не обрезается (перенос строк, ширина 1100).
## Запуск: godot --headless --path . res://tests/tradefix_probe.tscn

var _passes := 0
var _failures: Array[String] = []


func check(cond: bool, test_name: String) -> void:
	if cond:
		_passes += 1
		print("PASS: ", test_name)
	else:
		_failures.append(test_name)
		print("FAIL: ", test_name)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("RESULT: %d passed, %d failed" % [_passes, _failures.size()])
	if _failures.is_empty():
		print("ALL TESTS PASSED")
		get_tree().quit(0)
	else:
		print("FAILED TESTS: ", _failures)
		get_tree().quit(1)


func _wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	if FileAccess.file_exists("user://permadeath.lock"):
		DirAccess.remove_absolute("user://permadeath.lock")
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	add_child(main)
	await _wait(5)
	main.start_new_game()
	await _wait(5)

	# Тот же фикстур, что у кадров 146/147: ранг B, торговые навыки древа
	# (скидка 0.37 -> кламп 0.25, выкуп 0.39), мифриловый меч в сумке.
	main.set("gold", 5000)
	main.guild_system.load_data({"guild_points": 1500, "current_day": 1, "active_quests": {}})
	SkillTree.load_data({"available_sp": 20, "highest_level_awarded": 18,
		"highest_rank_awarded": 4,
		"learned": ["h_c1_shield_hand", "h_u6_panacea",
			"i_u1_haggle_sell", "i_u2_haggle_buy", "i_u3_trade_quota",
			"i_u4_merchant_trust", "i_u5_guild_broker", "i_u5_master_craft",
			"i_u6_tycoon", "h_u4_pilgrim_pace", "h_u6_hero_oskolye"]})
	SkillTree.sync_progression(18, 4, true)
	Inventory.add_item("mithril_sword", 1)
	await _wait(3)

	var buy := Merchants.get_buy_price(&"mithril_sword")
	var sell := Merchants.get_sell_price(&"mithril_sword")
	print("mithril: buy=", buy, " sell=", sell)
	check(buy == 900, "mithril buy price 900 with clamped discount")
	check(sell == 834, "mithril sell price 834 (0.39 bonus, sell < buy)")

	# Одна запись на предмет в списке торговли.
	var items: Array = main._trade_items_for("oleg")
	var mithril_rows := 0
	var mithril_entry := {}
	for it in items:
		if String(it.get("id", "")) == "mithril_sword":
			mithril_rows += 1
			mithril_entry = it
	check(mithril_rows == 1, "mithril_sword appears once in _trade_items_for")
	check(int(mithril_entry.get("sell_price", -1)) == 834,
		"mithril entry carries real sell_price 834")

	# Вкладка продажи: одна строка меча, итог сходится с суммой строк.
	main.open_trade_window("oleg")
	await _wait(3)
	var tw = main.get("_trade_window")
	tw.call("_select_tab", 1)
	await _wait(3)
	var entries: Array = tw.call("_entries_for_tab")
	var sell_rows := 0
	var shown_price := -1
	var manual_total := 0
	for it in entries:
		var p: int = TradeWindow.sell_price(it)
		manual_total += p * TradeWindow.sellable_count(it)
		if String(it.get("id", "")) == "mithril_sword":
			sell_rows += 1
			shown_price = p
	check(sell_rows == 1, "mithril_sword appears once in sell tab")
	check(shown_price == 834, "sell tab shows mithril at 834")
	var footer_total: int = tw.call("_sell_all_total")
	print("sell-all total=", footer_total, " manual sum=", manual_total)
	check(footer_total == manual_total and footer_total >= 834,
		"sell-all total equals sum of rows")

	# Реальная сделка платит 834.
	var gold_before := int(main.get("gold"))
	Events.trade_sell_requested.emit("oleg", "mithril_sword")
	await _wait(5)
	var gold_after := int(main.get("gold"))
	print("gold before=", gold_before, " after=", gold_after)
	check(gold_after - gold_before == 834, "real sale pays 834 gold")
	check(Inventory.get_count("mithril_sword") == 0, "mithril_sword leaves bag after sale")
	tw.close()
	await _wait(2)

	# Тост предупреждения: полный текст, перенос, без обрезки.
	var hud = main.get("hud")
	var warn := "Здесь почти непроглядная тьма. Без факела или фонаря дальше лучше не идти — свет продаётся у Тома."
	var font: Font = hud.get("_msg_label").get_theme_font("font")
	var full_w: float = font.get_string_size(warn, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	print("warning text width px=", full_w, " old label=900 new label=1100")
	check(full_w > 900.0, "warning text is wider than old 900px label (would clip)")
	hud.show_message(warn)
	await _wait(2)
	var lbl = hud.get("_msg_label")
	check(lbl.autowrap_mode != TextServer.AUTOWRAP_OFF, "msg label autowrap enabled")
	check(lbl.size.x >= 1100.0, "msg label width >= 1100")
	check(full_w <= lbl.size.x, "warning fits label width without clipping")
	check(lbl.get_line_count() * font.get_height(20) <= lbl.size.y,
		"wrapped lines fit label height")
	check(lbl.text == warn, "full warning text is set on the label")

	# Живой путь: вход в mine_depth_3 без света показывает то же предупреждение.
	Inventory.remove_item("torch_resin", 99)
	Inventory.remove_item("lantern_miner", 99)
	Inventory.remove_item("elixir_deepsight", 99)
	main.load_zone("mine_depth_3", Vector2i(47, 69))
	await _wait(10)
	check(String(hud.get("_msg_label").text).contains("непроглядная тьма"),
		"mine_depth_3 entry without light shows the warning")
	var live_lbl = hud.get("_msg_label")
	var live_w: float = font.get_string_size(String(live_lbl.text), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	check(live_w <= live_lbl.size.x, "live warning fits label width (not clipped)")
