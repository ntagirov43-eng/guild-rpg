extends Node
## Часть 1 «Сон + предметы + графика карты» (2026-12-07):
## кат-сцена сна (закат -> ночь -> рассвет, 3.4 с, пропуск по тапу),
## прямые расходники (трава +8 HP, ягода +5 HP), зелёные квадраты
## в пепельных пустошах убраны.
## Запуск: godot --headless --path . res://tests/sleep_probe.tscn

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


func _wait_sec(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _spawn_main() -> Node:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var m = packed.instantiate()
	add_child(m)
	return m


func _run() -> void:
	TimeSystem.frozen = true
	var main = await _spawn_main()
	await _wait(5)
	check(main.get("_sleep_cutscene") != null, "sleep: кат-сцена создана в main")
	var cs = main.get("_sleep_cutscene")
	check(not cs.is_playing(), "sleep: кат-сцена не играет на старте")
	check(not cs.visible, "sleep: кат-сцена скрыта на старте")
	var zzs: Array = cs.get("_zzz_labels")
	check(zzs.size() == 3 and String((zzs[0] as Label).text) == "Z", "sleep: глиф Zzz — три метки Z")
	main.start_new_game()
	await _wait(3)
	check(main.player != null, "boot: игрок создан")

	# ---------- Предметы: белые списки и эффекты ----------
	check(InventoryScreen.USABLE_IDS.has("herb") and InventoryScreen.USABLE_IDS.has("berry"), "items: трава/ягоды в USABLE_IDS экрана инвентаря")
	check(RpgMenu.USABLE_IDS.has("herb") and RpgMenu.USABLE_IDS.has("berry"), "items: трава/ягоды в USABLE_IDS меню")
	check(GuildData.CONSUMABLE_ORDER.has("herb") and GuildData.CONSUMABLE_ORDER.has("berry"), "items: трава/ягоды в CONSUMABLE_ORDER HUD")
	check(int(Crafting.get_use_effect("herb").get("heal", 0)) == 8, "items: трава лечит 8 HP")
	check(int(Crafting.get_use_effect("berry").get("heal", 0)) == 5, "items: ягода лечит 5 HP")

	# ---------- Предметы: живое применение ----------
	main.set_player_hp(50)
	Inventory.add_item("herb", 3)
	Inventory.add_item("berry", 2)
	Inventory.add_item("health_potion", 1)
	Events.item_use_requested.emit("herb")
	await _wait(2)
	check(Progress.get_hp() == 58, "items: трава +8 HP (стало %d)" % Progress.get_hp())
	check(Inventory.get_count("herb") == 2, "items: трава потрачена по 1 (осталось %d)" % Inventory.get_count("herb"))
	Events.item_use_requested.emit("berry")
	await _wait(2)
	check(Progress.get_hp() == 63, "items: ягода +5 HP (стало %d)" % Progress.get_hp())
	check(Inventory.get_count("berry") == 1, "items: ягода потрачена по 1")
	main.set_player_hp(main.player_max_hp)
	Events.item_use_requested.emit("herb")
	await _wait(2)
	check(Inventory.get_count("herb") == 2, "items: при полном HP трава НЕ тратится")
	check(Progress.get_hp() == main.player_max_hp, "items: при полном HP лечение не нужно")
	main.set_player_hp(20)
	Events.item_use_requested.emit("health_potion")
	await _wait(2)
	check(Progress.get_hp() == 60, "items: зелье +40 HP, регрессии нет (стало %d)" % Progress.get_hp())
	check(Inventory.get_count("health_potion") == 0, "items: зелье потрачено")

	# ---------- Карта: пустоши без зелёных квадратов ----------
	main.load_zone("ash_wastes", Vector2i(48, 36))
	await _wait(3)
	var green := 0
	var road := 0
	for cell in main.ground.get_used_cells():
		var src: int = main.ground.get_cell_source_id(cell)
		if src == 1:
			green += 1
		elif src == 13:
			road += 1
	check(green == 0, "map: в пустошах нет зелёных клеток травы (найдено %d)" % green)
	check(road > 0, "map: каменная дорога пустошей на месте (%d клеток)" % road)

	# ---------- Сон: полная кат-сцена ----------
	TimeSystem.load_data({"day": 1, "hour": 21, "minute": 30})
	main.load_zone("house_interior", Vector2i(5, 7))
	await _wait(3)
	var player = main.player
	main.set_player_hp(40)
	player.set_stamina(10.0)
	player.apply_status(CombatStatusData.StatusEffect.POISON, 6.0, 3.0)
	check(player.has_status(CombatStatusData.StatusEffect.POISON), "sleep: яд наложен до сна")
	main._rest_at_bed()
	await _wait_sec(0.5)
	check(cs.is_playing(), "sleep: кат-сцена играет после _rest_at_bed")
	check(cs.visible, "sleep: кат-сцена видима")
	check(GamePause.is_blocked(), "sleep: игра на паузе во время кат-сцены")
	await _wait_sec(1.9)
	var t: Dictionary = TimeSystem.now()
	check(int(t["hour"]) == 6 and int(t["minute"]) == 0, "sleep: время переведено на 06:00 (стало %02d:%02d)" % [int(t["hour"]), int(t["minute"])])
	check(TimeSystem.get_day() == 2, "sleep: день +1 (стало %d)" % TimeSystem.get_day())
	check(Progress.get_hp() == main.player_max_hp, "sleep: HP полное после сна")
	check(player.get_stamina() >= player.get_stamina_max() - 0.01, "sleep: выносливость полная после сна")
	check(not player.has_status(CombatStatusData.StatusEffect.POISON), "sleep: яд снят сном")
	await _wait_sec(1.8)
	check(not cs.is_playing(), "sleep: кат-сцена завершилась за 3.4 с")
	check(not GamePause.open_windows().has(&"sleep_cutscene"), "sleep: окно кат-сцены снято со стека паузы")
	# Диалог «Вы отдохнули» открывается сразу после кат-сцены и САМ держит
	# паузу (DialogWindow, окно dialog_window) — это штатное поведение,
	# а не зависшая пауза кат-сцены.
	check(GamePause.open_windows().has(&"dialog_window"), "sleep: диалог «Вы отдохнули» открыт после сна")
	GamePause.window_close_requested.emit(&"dialog_window")
	await _wait(2)
	check(not GamePause.is_blocked(), "sleep: пауза снята после закрытия диалога")
	check(not get_tree().paused, "sleep: дерево не на паузе после сна и диалога")

	# ---------- Сон: пропуск по тапу ----------
	TimeSystem.load_data({"day": 2, "hour": 22, "minute": 0})
	main._rest_at_bed()
	await _wait_sec(0.9)
	check(cs.is_playing(), "sleep-skip: кат-сцена играет перед пропуском")
	var ev := InputEventScreenTouch.new()
	ev.pressed = true
	ev.position = Vector2(576, 324)
	cs._input(ev)
	await _wait_sec(0.5)
	check(not cs.is_playing(), "sleep-skip: тап после 0.6 с завершает кат-сцену")
	var t2: Dictionary = TimeSystem.now()
	check(int(t2["hour"]) == 6 and TimeSystem.get_day() == 3, "sleep-skip: пропуск всё равно переводит время на 06:00 дня 3")

	# ---------- Сон: ранний тап не пропускает ----------
	TimeSystem.load_data({"day": 3, "hour": 22, "minute": 0})
	main._rest_at_bed()
	await _wait_sec(0.2)
	var ev2 := InputEventScreenTouch.new()
	ev2.pressed = true
	ev2.position = Vector2(576, 324)
	cs._input(ev2)
	await _wait_sec(0.3)
	check(cs.is_playing(), "sleep-skip: тап до 0.6 с НЕ пропускает кат-сцену")
	await _wait_sec(3.5)
	check(not cs.is_playing(), "sleep-skip: кат-сцена сама завершилась после раннего тапа")
	var t3: Dictionary = TimeSystem.now()
	check(int(t3["hour"]) == 6 and TimeSystem.get_day() == 4, "sleep-skip: после раннего тапа время всё равно переведено на 06:00 дня 4")
