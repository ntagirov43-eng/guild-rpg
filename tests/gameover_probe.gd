extends Node
## Часть 1 (Gemini) + решение пользователя 2026-12-07 11:55: смерть — конец игры.
## КЛАССИЧЕСКИЙ GAME OVER: при HP=0 — экран «ВЫ ПОГИБЛИ» с кнопками
## «Загрузить сохранение» / «В титульный экран». Сейв НЕ стирается,
## permadeath.lock НЕ создаётся, штрафа нет, пробуждения дома нет.
## Проба: смерть → экран показан; «Загрузить сохранение» → герой жив с
## сохранённым прогрессом; «В титульный экран» → выход без потери сейва;
## повторная смерть не зацикливается; lock не создаётся.
## Плюс проверка трёх остальных модулей части 1: небо, имена NPC, желе.
## Запуск: godot --headless --path . res://tests/gameover_probe.tscn

var _passes := 0
var _failures: Array[String] = []

const LOCK := "user://permadeath.lock"
const SAVE := "user://guild_rpg_save.json"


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


func _time_total_minutes() -> int:
	var t: Dictionary = TimeSystem.now()
	return int(t["day"]) * 1440 + int(t["hour"]) * 60 + int(t["minute"])


func _has_reaper_texture(root: Node) -> bool:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is TextureRect and (n as TextureRect).texture != null:
			if (n as TextureRect).texture.resource_path == "res://assets/ui/permadeath_reaper.jpg":
				return true
		for c: Node in n.get_children():
			stack.append(c)
	return false


func _find_label_with_text(root: Node, text: String) -> Label:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Label and String((n as Label).text) == text:
			return n as Label
		for c: Node in n.get_children():
			stack.append(c)
	return null


func _find_label_containing(root: Node, part: String) -> Label:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Label and String((n as Label).text).contains(part):
			return n as Label
		for c: Node in n.get_children():
			stack.append(c)
	return null


func _spawn_main() -> Node:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var m = packed.instantiate()
	add_child(m)
	return m


func _run() -> void:
	TimeSystem.frozen = true
	if FileAccess.file_exists(LOCK):
		DirAccess.remove_absolute(LOCK)
	var main = await _spawn_main()
	await _wait(5)
	check(main.title_layer != null, "boot: игра стартует с титульного экрана")
	check(main.player != null, "boot: мир/игрок создаются")
	check(main.get("_game_over_layer") == null, "boot: экрана GAME OVER нет")
	check(not _has_reaper_texture(main), "boot: фото жнеца нигде не показывается")
	check(main.get("_interior_backdrop") != null, "boot: InteriorBackdrop создан")
	check(main.get("_recovery") == null, "boot: RecoverySystem НЕ подключён")
	main.start_new_game()
	await _wait(3)

	# ---------- Имена NPC: «Профессия Имя», без «Житель» ----------
	check(NpcIdentity.get_display_name("oleg") == "Кузнец Олег", "npc: Кузнец Олег")
	check(NpcIdentity.get_display_name("boris") == "Сторож Борис", "npc: Сторож Борис")
	check(NpcIdentity.get_display_name("marta") == "Торговка Марта", "npc: Торговка Марта")
	check(NpcIdentity.get_display_name("tom") == "Плотник Том", "npc: Плотник Том")
	check(NpcIdentity.get_display_name("anna") == "Травница Анна", "npc: Травница Анна")
	check(NpcIdentity.get_display_name("edward") == "Глава гильдии Эдвард", "npc: Глава гильдии Эдвард")
	check(NpcIdentity.get_display_name("elder") == "Староста Фёдор", "npc: Староста Фёдор")
	check(NpcIdentity.strip_legacy_prefix("Житель Том") == "Плотник Том", "npc: strip_legacy_prefix('Житель Том')")
	check(NpcIdentity.strip_legacy_prefix("Жительница Анна") == "Травница Анна", "npc: strip_legacy_prefix('Жительница Анна')")
	check(NpcIdentity.strip_legacy_prefix("Торговец Марта") == "Торговка Марта", "npc: strip_legacy_prefix('Торговец Марта')")
	var badge := NpcIdentity.create_badge("oleg")
	check(badge != null and badge.get_child_count() == 1, "npc: бейдж профессии создаётся")
	check(String(badge.get_child(0).text) == "Кузнец", "npc: бейдж показывает профессию")

	# ---------- Бейдж и подпись над головой в живой деревне ----------
	# Олег на улице только 16:00–18:00 (расписание ResidentLife) — ставим 16:30.
	TimeSystem.load_data({"day": 1, "hour": 16, "minute": 30})
	main.load_zone("village", Vector2i(56, 20))  # было (58,14) — теперь внутри дома Олега
	await _wait(3)
	var oleg_node: Node = null
	for n in get_tree().get_nodes_in_group("interactables"):
		if String(n.get("action_id")) == "villager_a":
			oleg_node = n
			break
	check(oleg_node != null, "npc: Олег есть в деревне (villager_a)")
	if oleg_node != null:
		check(String(oleg_node.get("title")) == "Кузнец Олег", "npc: подпись над головой — «Кузнец Олег» (было '%s')" % String(oleg_node.get("title")))
		check(oleg_node.get_node_or_null("NpcBadge") != null, "npc: бейдж-плашка прикреплён к узлу Олега")

	# ---------- Звёздное небо: только интерьеры ----------
	main.load_zone("house_interior", Vector2i(5, 7))
	await _wait(3)
	var backdrop = main.get("_interior_backdrop")
	check(backdrop.is_active(), "backdrop: небо активно в house_interior")
	check(backdrop.is_interior("guild_interior") and backdrop.is_interior("marta_house"), "backdrop: интерьеры опознаются")
	check(not backdrop.is_interior("village") and not backdrop.is_interior("forest"), "backdrop: открытые зоны — не интерьеры")
	main.load_zone("village", Vector2i(20, 16))
	await _wait(3)
	check(not backdrop.is_active(), "backdrop: небо выключено в деревне")

	# ---------- Желейные кнопки: физика на паузе, клики не ломаются ----------
	var btn := Button.new()
	btn.size = Vector2(120, 40)
	btn.text = "Тест"
	add_child(btn)
	JellyUI.attach_button(btn, "indigo")
	check(btn.process_mode == Node.PROCESS_MODE_ALWAYS, "jelly: process_mode всегда (работает на паузе)")
	var pressed_flag := [false]
	btn.pressed.connect(func() -> void: pressed_flag[0] = true)
	btn.button_down.emit()
	await _wait_sec(0.15)
	check(btn.scale.is_equal_approx(Vector2(1.13, 0.84)), "jelly: squash (1.13, 0.84) при нажатии (scale=%s)" % str(btn.scale))
	btn.button_up.emit()
	await _wait_sec(0.7)
	check(btn.scale.is_equal_approx(Vector2.ONE), "jelly: rebound возвращается к (1, 1) (scale=%s)" % str(btn.scale))
	btn.pressed.emit()
	check(pressed_flag[0], "jelly: сигнал pressed проходит, клики не ломаются")

	# ---------- Смерть 1: GAME OVER, «Загрузить сохранение» ----------
	main.load_zone("village", Vector2i(20, 16))
	await _wait(3)
	main.set_player_hp(main.player_max_hp)
	main.gold = 1000
	Inventory.add_item("wood", 3)
	check(main.save_game(), "death: сейв пишется до смерти")
	check(FileAccess.file_exists(SAVE), "death: файл сейва существует")
	var snap: Dictionary = main.get_save_data()
	var gold_saved: int = int(snap["gold"])
	TimeSystem.load_data({"day": 1, "hour": 10, "minute": 0})
	var minutes_before: int = _time_total_minutes()
	main.note_attacker("Теневая гончая")
	main.player.take_damage(99999)
	await _wait(5)
	var layer = main.get("_game_over_layer")
	check(layer != null, "death: экран GAME OVER показан")
	if layer != null:
		check(_find_label_with_text(layer, "ВЫ ПОГИБЛИ") != null, "death: заголовок «ВЫ ПОГИБЛИ»")
		check(_find_label_containing(layer, "Теневая гончая") != null, "death: имя убийцы на экране")
		var load_btn: Button = layer.find_child("LoadSaveButton", true, false)
		var title_btn: Button = layer.find_child("TitleButton", true, false)
		check(load_btn != null and title_btn != null, "death: обе кнопки на экране")
		check(load_btn != null and not load_btn.disabled, "death: «Загрузить сохранение» активна при живом сейве")
		check(load_btn != null and String(load_btn.text) == "Загрузить сохранение", "death: подпись кнопки загрузки")
		check(title_btn != null and String(title_btn.text) == "В титульный экран", "death: подпись кнопки титула")
	check(not FileAccess.file_exists(LOCK), "death: lock не создаётся")
	check(FileAccess.file_exists(SAVE), "death: сейв НЕ стёрт")
	check(main.current_zone == "village", "death: телепорта нет — герой остался где пал (zone=%s)" % main.current_zone)
	check(main.player_hp == 0, "death: герой мёртв до загрузки (hp=%d)" % main.player_hp)
	check(main.gold == 1000, "death: штрафа золота нет (gold=%d)" % main.gold)
	check(_time_total_minutes() - minutes_before == 0, "death: время не сдвигается (delta=%d)" % (_time_total_minutes() - minutes_before))
	check(not _has_reaper_texture(main), "death: фото жнеца не показывается")
	# «Загрузить сохранение»: герой жив, прогресс — из сейва.
	var load_btn1: Button = (main.get("_game_over_layer") as CanvasLayer).find_child("LoadSaveButton", true, false)
	load_btn1.pressed.emit()
	await _wait(5)
	check(main.get("_game_over_layer") == null, "death: экран закрылся после загрузки")
	check(main.player_hp > 0, "death: герой жив после загрузки (hp=%d)" % main.player_hp)
	check(Progress.get_hp() > 0, "death: Progress HP > 0 после загрузки")
	check(main.gold == gold_saved, "death: золото из сейва (gold=%d, saved=%d)" % [main.gold, gold_saved])
	check(not main.is_title_open(), "death: загрузка вернула в игру, а не на титул")
	check(not FileAccess.file_exists(LOCK), "death: lock не создаётся и после загрузки")
	main.queue_free()
	await _wait(3)

	# ---------- Смерть 2: «В титульный экран», затем «Продолжить», смерть 3 ----------
	var main2 = await _spawn_main()
	await _wait(5)
	main2.start_new_game()
	await _wait(3)
	main2.load_zone("forest", Vector2i(4, 23))
	await _wait(3)
	main2.set_player_hp(main2.player_max_hp)
	check(main2.save_game(), "death2: сейв пишется до смерти в лесу")
	var gold2: int = main2.gold
	main2.player.take_damage(99999)
	await _wait(5)
	check(main2.get("_game_over_layer") != null, "death2: экран GAME OVER в лесу показан")
	check(main2.current_zone == "forest", "death2: телепорта нет и в лесу")
	var title_btn2: Button = (main2.get("_game_over_layer") as CanvasLayer).find_child("TitleButton", true, false)
	title_btn2.pressed.emit()
	await _wait(3)
	check(main2.get("_game_over_layer") == null, "death2: экран закрылся по «В титульный экран»")
	check(main2.is_title_open(), "death2: открыт титульный экран")
	check(FileAccess.file_exists(SAVE), "death2: сейв на месте после выхода на титул")
	check(main2.gold == gold2, "death2: золото не изменилось")
	check(not FileAccess.file_exists(LOCK), "death2: lock не создаётся")
	main2.start_continue_game()
	await _wait(3)
	check(main2.player_hp > 0, "death2: «Продолжить» вернула живого героя")
	check(not main2.is_title_open(), "death2: «Продолжить» закрыла титул")
	# Смерть 3 подряд: экран показывается снова, без зацикливания.
	main2.player.take_damage(99999)
	await _wait(5)
	check(main2.get("_game_over_layer") != null, "death3: третья смерть — экран снова показан, без цикла")
	var load_btn3: Button = (main2.get("_game_over_layer") as CanvasLayer).find_child("LoadSaveButton", true, false)
	load_btn3.pressed.emit()
	await _wait(5)
	check(main2.get("_game_over_layer") == null and main2.player_hp > 0,
		"death3: загрузка после третьей смерти оживляет героя")
	check(not FileAccess.file_exists(LOCK), "death3: lock не создаётся при повторных смертях")
	main2.queue_free()
	await _wait(2)
