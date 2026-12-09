extends Node
## Лесные девы (заход 2026-12-07): спавн по клеткам, диалоги с портретами,
## доверие 0..5, подарок/благословение раз в день, лор 3+, сейв/загрузка,
## примирение с MaidensGiftSystem (девы — только в системе 0..5).
## Запуск: godot --headless --path . res://tests/maidens_probe.tscn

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


func _protect(main: Node) -> void:
	# Герой не должен умереть между проверками (оборотень/гончие в hound_forest).
	main.set_player_hp(int(main.get("player_max_hp")))
	var player: Node = main.get("player") as Node
	if player != null:
		var combat: Variant = player.get("_combat")
		if combat != null and combat.has_method("grant_invuln"):
			combat.grant_invuln(300.0)


func _find_action(actions: Array, needle: String) -> Dictionary:
	for a_var: Variant in actions:
		var a: Dictionary = a_var
		if String(a.get("label", "")).contains(needle):
			return a
	return {}


func _finish_dialogue(dlg2: Node) -> bool:
	# Докрутить диалог до конца: сначала дочитать строку, потом следующая.
	var guard := 0
	while dlg2 != null and dlg2.is_active() and guard < 80:
		guard += 1
		if bool(dlg2.get("_typing")):
			dlg2.call("_complete_line")
		else:
			dlg2.call("_next_line")
		await _wait(1)
	return dlg2 == null or not dlg2.is_active()


func _maiden_node(main: Node, mid: String) -> Node2D:
	for n in get_tree().get_nodes_in_group("forest_maidens"):
		if String(n.get_meta("maiden_id", "")) == mid:
			return n as Node2D
	return null


func _panel_actions(main: Node) -> Array:
	var hud: Node = main.get("hud") as Node
	if hud == null:
		return []
	var provider: Variant = hud.get("_npc_provider")
	if provider is Callable and (provider as Callable).is_valid():
		return (provider as Callable).call()
	return []


func _run() -> void:
	TimeSystem.frozen = true
	var main = _spawn_main()
	await _wait(5)
	main.start_new_game()
	await _wait_sec(0.5)
	TimeSystem.load_data({"day": 1, "hour": 10, "minute": 0})
	_protect(main)

	var maidens: Node = main.get("forest_maidens") as Node
	check(maidens != null, "maidens: узел forest_maidens создан в main._ready")
	if maidens == null:
		return

	# ---------- 1. данные: 3 девы, портреты всех эмоций, спрайты карты ----------
	check(ForestMaidensData.MAIDENS.size() == 3, "maidens data: ровно 3 девы")
	for mid in ["sylvia", "luna", "aurelia"]:
		var cfg: Dictionary = ForestMaidensData.MAIDENS[mid]
		check(String(cfg["zone"]) != "" and (cfg["cell"] as Vector2i) != Vector2i.ZERO,
			"maidens data: %s — зона и клетка заданы" % mid)
		check(ForestMaidensData.get_map_sprite(mid) != null,
			"maidens data: спрайт на карте %s не null" % mid)
		var exprs: Dictionary = cfg["expressions"]
		var all_portraits := true
		for mood in exprs.keys():
			if ForestMaidensData.get_portrait(mid, String(mood)) == null:
				all_portraits = false
		check(all_portraits, "maidens data: все %d портретов %s не null" % [exprs.size(), mid])
		for gid in Array(cfg["gifts"]):
			var info: Dictionary = Inventory.get_item_info(String(gid))
			check(String(info.get("name", String(gid))) != String(gid),
				"maidens data: подарок %s существует в каталоге" % String(gid))

	# ---------- 2. спавн Сильвии в forest_2 ----------
	main.load_zone("forest_2", Vector2i(2, 35))
	await _wait_sec(0.8)
	_protect(main)
	var sylvia := _maiden_node(main, "sylvia")
	check(sylvia != null, "maidens spawn: Сильвия появилась в forest_2")
	if sylvia != null:
		check(sylvia.global_position == main.cell_center(Vector2i(48, 44)),
			"maidens spawn: Сильвия стоит на клетке (48,44)")
		var spr: Sprite2D = null
		for c in sylvia.get_children():
			if c is Sprite2D:
				spr = c as Sprite2D
		check(spr != null and spr.texture != null, "maidens spawn: у Сильвии есть спрайт с текстурой")
		check(get_tree().get_nodes_in_group("forest_maidens").size() == 1,
			"maidens spawn: в forest_2 ровно одна дева (без дублей)")

	# ---------- 3. спавн Луны в hound_forest; волки далеко ----------
	main.load_zone("hound_forest", Vector2i(2, 35))
	await _wait_sec(0.8)
	_protect(main)
	var luna := _maiden_node(main, "luna")
	check(luna != null, "maidens spawn: Луна появилась в hound_forest")
	if luna != null:
		check(luna.global_position == main.cell_center(Vector2i(14, 24)),
			"maidens spawn: Луна стоит на клетке (14,24)")
		var near_monster := false
		for m in get_tree().get_nodes_in_group("monsters"):
			if (m as Node2D).global_position.distance_to(luna.global_position) < 96.0:
				near_monster = true
		check(not near_monster, "maidens spawn: рядом с Луной (96 px) нет монстров")
		# Статично: все точки спавна волков/оборотня >= 14 клеток от (14,24).
		var min_d := 999.0
		for c in WolfPackSpawner.EXTRA_WOLVES.get("hound_forest", []):
			min_d = minf(min_d, Vector2(c).distance_to(Vector2(14, 24)))
		for c in WolfPackSpawner.WEREWOLF_SPOTS.get("hound_forest", []):
			min_d = minf(min_d, Vector2(c).distance_to(Vector2(14, 24)))
		check(min_d >= 14.0, "maidens spawn: ближайшая точка волков в %.1f клетках от Луны (>=14)" % min_d)

	# ---------- 4. спавн Аурелии в gloam_grove ----------
	main.load_zone("gloam_grove", Vector2i(2, 35))
	await _wait_sec(0.8)
	_protect(main)
	var aurelia := _maiden_node(main, "aurelia")
	check(aurelia != null, "maidens spawn: Аурелия появилась в gloam_grove")
	if aurelia != null:
		check(aurelia.global_position == main.cell_center(Vector2i(28, 24)),
			"maidens spawn: Аурелия стоит на клетке (28,24)")

	# ---------- 5. знакомство с Сильвией: интро с портретом, потом панель ----------
	main.load_zone("forest_2", Vector2i(2, 35))
	await _wait_sec(0.8)
	_protect(main)
	sylvia = _maiden_node(main, "sylvia")
	var player := main.get("player") as Node2D
	player.global_position = sylvia.global_position + Vector2(48, 0)
	await _wait(3)
	var hud: Node = main.get("hud") as Node
	var dlg2: Node = hud.get("_dlg2") as Node
	check(main.try_interact(), "maidens interact: try_interact рядом с Сильвией вернул true")
	await _wait_sec(0.4)
	check(dlg2.is_active(), "maidens interact: интро-диалог открылся (dlg2 active)")
	var prect: TextureRect = dlg2.get("_portrait_rect") as TextureRect
	check(prect != null and prect.texture != null, "maidens interact: у реплики есть PNG-портрет")
	check(await _finish_dialogue(dlg2), "maidens interact: интро-диалог докрутился до конца")
	await _wait(3)
	check(hud.is_panel_open(), "maidens interact: после интро открылась панель девы")
	var acts: Array = _panel_actions(main)
	check(not _find_action(acts, "Поговорить").is_empty(), "maidens panel: кнопка разговора есть")
	check(not _find_action(acts, "Подарить").is_empty(), "maidens panel: кнопки подарков есть")
	check(not _find_action(acts, "Благословение").is_empty(), "maidens panel: кнопка благословения есть")
	check(not _find_action(acts, "Откровенный разговор").is_empty(), "maidens panel: кнопка лора есть")
	check(bool(_find_action(acts, "Откровенный разговор").get("disabled", false)),
		"maidens panel: лор недоступен при доверии 0")
	check(bool(_find_action(acts, "Благословение").get("disabled", false)),
		"maidens panel: благословение недоступно при доверии 0")

	# ---------- 6. разговор: доверие не растёт, панель возвращается ----------
	var talk: Dictionary = _find_action(acts, "Поговорить")
	(talk.get("action", Callable()) as Callable).call()
	await _wait_sec(0.3)
	check(dlg2.is_active(), "maidens talk: диалог разговора открылся")
	check(await _finish_dialogue(dlg2), "maidens talk: диалог разговора докрутился")
	await _wait(3)
	check(hud.is_panel_open(), "maidens talk: после разговора панель вернулась")
	check(maidens.get_trust("sylvia") == 0, "maidens talk: разговор не даёт доверие (0)")

	# ---------- 7. подарок: +1, ягода уходит, повтор в тот же день закрыт ----------
	var berry_before: int = Inventory.get_count("berry")
	Inventory.add_item("berry", 2)
	acts = _panel_actions(main)
	var gift: Dictionary = _find_action(acts, "Подарить")
	check(not gift.is_empty() and not bool(gift.get("disabled", true)),
		"maidens gift: кнопка подарка активна, когда ягода в сумке")
	(gift.get("action", Callable()) as Callable).call()
	await _wait_sec(0.3)
	check(dlg2.is_active(), "maidens gift: диалог-реакция на подарок открылся")
	check(await _finish_dialogue(dlg2), "maidens gift: реакция докрутилась")
	check(maidens.get_trust("sylvia") == 1, "maidens gift: доверие Сильвии 1 после подарка")
	check(Inventory.get_count("berry") == berry_before + 1,
		"maidens gift: ягода реально ушла из сумки (было %d, стало %d)" % [berry_before + 2, Inventory.get_count("berry")])
	await _wait(3)
	acts = _panel_actions(main)
	gift = _find_action(acts, "Подарить")
	check(bool(gift.get("disabled", false)), "maidens gift: второй подарок в тот же день недоступен")

	# ---------- 8. благословение: полный хил + 2 травы, повтор закрыт ----------
	acts = _panel_actions(main)
	var bless: Dictionary = _find_action(acts, "Благословение")
	check(not bless.is_empty() and not bool(bless.get("disabled", true)),
		"maidens bless: благословение открыто при доверии 1")
	main.set_player_hp(20)
	await _wait(3)
	var herb_before: int = Inventory.get_count("herb")
	(bless.get("action", Callable()) as Callable).call()
	await _wait_sec(0.3)
	check(dlg2.is_active(), "maidens bless: диалог благословения открылся")
	check(await _finish_dialogue(dlg2), "maidens bless: диалог благословения докрутился")
	check(int(main.get("player_hp")) == int(main.get("player_max_hp")),
		"maidens bless: HP полное после благословения (%d/%d)" % [int(main.get("player_hp")), int(main.get("player_max_hp"))])
	check(Inventory.get_count("herb") == herb_before + 2,
		"maidens bless: +2 травы от благословения (было %d, стало %d)" % [herb_before, Inventory.get_count("herb")])
	await _wait(3)
	acts = _panel_actions(main)
	bless = _find_action(acts, "Благословение")
	check(bool(bless.get("disabled", false)), "maidens bless: второе благословение в тот же день недоступно")

	# ---------- 9. лор: закрыт при 1, открыт при 3 ----------
	acts = _panel_actions(main)
	check(bool(_find_action(acts, "Откровенный разговор").get("disabled", false)),
		"maidens lore: лор недоступен при доверии 1")
	var saved: Dictionary = maidens.save_data()
	(saved["trust"] as Dictionary)["sylvia"] = 3
	maidens.load_data(saved)
	acts = _panel_actions(main)
	var lore: Dictionary = _find_action(acts, "Откровенный разговор")
	check(not lore.is_empty() and not bool(lore.get("disabled", true)),
		"maidens lore: лор открыт при доверии 3")
	(lore.get("action", Callable()) as Callable).call()
	await _wait_sec(0.3)
	check(dlg2.is_active(), "maidens lore: лор-диалог открылся")
	check(await _finish_dialogue(dlg2), "maidens lore: лор-диалог докрутился")

	# ---------- 10. новый день: подарок и благословение снова доступны ----------
	TimeSystem.load_data({"day": 2, "hour": 10, "minute": 0})
	await _wait(3)
	acts = _panel_actions(main)
	gift = _find_action(acts, "Подарить")
	check(not bool(gift.get("disabled", true)), "maidens day: на 2-й день подарок снова доступен")
	bless = _find_action(acts, "Благословение")
	check(not bool(bless.get("disabled", true)), "maidens day: на 2-й день благословение снова доступно")

	# ---------- 11. повторная встреча: интро не повторяется, сразу панель ----------
	hud.close_panels(true)
	await _wait(3)
	check(not hud.is_panel_open(), "maidens remeet: панель закрыта перед повтором")
	player.global_position = sylvia.global_position + Vector2(48, 0)
	await _wait(3)
	check(main.try_interact(), "maidens remeet: повторный try_interact вернул true")
	await _wait_sec(0.3)
	check(not dlg2.is_active(), "maidens remeet: интро НЕ повторяется при второй встрече")
	check(hud.is_panel_open(), "maidens remeet: панель открылась сразу")

	# ---------- 12. сейв/загрузка: доверие переживает цикл ----------
	var bucket := {}
	Events.save_collect.emit(bucket)
	check(bucket.has("forest_maidens"), "maidens save: save_collect кладёт forest_maidens")
	check(int((bucket["forest_maidens"] as Dictionary).get("trust", {}).get("sylvia", -1)) == 3,
		"maidens save: в бакете доверие Сильвии 3")
	maidens.load_data({})
	check(maidens.get_trust("sylvia") == 0, "maidens save: сброс load_data({}) обнуляет доверие")
	Events.load_apply.emit(bucket)
	check(maidens.get_trust("sylvia") == 3, "maidens save: load_apply возвращает доверие 3")
	check(main.save_game(), "maidens save: save_game() на диск — ok")
	maidens.load_data({})
	check(main.load_game(), "maidens save: load_game() с диска — ok")
	check(maidens.get_trust("sylvia") == 3, "maidens save: после load_game() доверие 3")
	# После загрузки с диска зона пересобралась — дева на месте.
	await _wait_sec(0.8)
	sylvia = _maiden_node(main, "sylvia")
	check(sylvia != null, "maidens save: после load_game() Сильвия снова на месте")

	# ---------- 13. примирение с MaidensGiftSystem ----------
	check(not MaidensGiftSystem.GIRL_PROFILES.has("sylvia"), "gifts: Сильвии нет в MaidensGiftSystem")
	check(not MaidensGiftSystem.GIRL_PROFILES.has("luna"), "gifts: Луны нет в MaidensGiftSystem")
	check(not MaidensGiftSystem.GIRL_PROFILES.has("aurelia"), "gifts: Аурелии нет в MaidensGiftSystem")
	check(MaidensGiftSystem.GIRL_PROFILES.has("marta"), "gifts: Марта осталась в MaidensGiftSystem")
	check(MaidensGiftSystem.GIRL_PROFILES.has("anna"), "gifts: Анна осталась в MaidensGiftSystem")
	main.maidens_gifts.load_data({"affection": {"sylvia": 100, "luna": 100, "aurelia": 100}, "gifts_today": {}})
	var bonus: Dictionary = main.maidens_gifts.get_total_bonuses()
	check(int(bonus["max_hp"]) == 0 and int(bonus["damage"]) == 0 and float(bonus["poison_resist"]) == 0.0,
		"gifts: старый affection дев не даёт бонусов (max_hp %d, dmg %d, poison %.2f)" % [int(bonus["max_hp"]), int(bonus["damage"]), float(bonus["poison_resist"])])
	check(main.maidens_gifts.build_gift_actions(main, "sylvia").is_empty(),
		"gifts: у Сильвии нет кнопок в gift-системе")
