extends Node
## Проба подарков (заход 2026-12-07): доверие Марты/Анны, лимит 2/день,
## бонусы к статам героя, кнопки в панели жителя, сейв подарков.
## Запуск: godot --headless --path . res://tests/gifts_probe.tscn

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


func _spawn_main() -> Node:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var m = packed.instantiate()
	add_child(m)
	return m


func _run() -> void:
	var m := _spawn_main()
	await _wait(5)
	var gifts: Node = m.maidens_gifts
	check(gifts != null, "gifts: узел MaidensGiftSystem создан")
	check(gifts.get_affection("anna") == 0, "gifts: начальное доверие Анны 0")

	# 1) Любимый подарок Анне: лунный чай +22 доверия.
	Inventory.add_item("gift_moon_tea", 3)
	var r1: Dictionary = gifts.give_gift(m, "anna", "gift_moon_tea")
	check(bool(r1["ok"]) and int(r1["gain"]) == 22, "gifts: любимый подарок Анне +22 (получено %s)" % str(r1))
	check(gifts.get_affection("anna") == 22, "gifts: доверие Анны 22")

	# 2) Второй подарок в тот же день — ок, третий — отказ (лимит 2/день).
	Inventory.add_item("gift_honey_pie", 2)
	var r2: Dictionary = gifts.give_gift(m, "anna", "gift_honey_pie")
	check(bool(r2["ok"]), "gifts: второй подарок в день принят")
	var r3: Dictionary = gifts.give_gift(m, "anna", "gift_honey_pie")
	check(not bool(r3["ok"]), "gifts: третий подарок в день отклонён (лимит 2)")

	# 3) Бонус Анны: доверие 22+16=38 -> 1 тир (25) -> +8 макс. HP.
	var bonuses: Dictionary = gifts.get_total_bonuses()
	check(int(bonuses["max_hp"]) == 8, "gifts: бонус Анны +8 макс. HP (получено %s)" % str(bonuses))
	check(m.player_max_hp == 108, "gifts: макс. HP героя 108 (получено %d)" % m.player_max_hp)

	# 4) Подарок Марте: янтарный гребень — любимый, max(22, 20) = +22.
	Inventory.add_item("gift_amber_comb", 1)
	var r4: Dictionary = gifts.give_gift(m, "marta", "gift_amber_comb")
	check(bool(r4["ok"]) and int(r4["gain"]) == 22, "gifts: любимый подарок Марте +22")
	check(int(gifts.get_total_bonuses()["defense"]) == 0, "gifts: защита Марты 0 при доверии 22 (тир 0)")

	# 5) Кнопки подарков строятся в панели жителя (у Анны — чай в сумке).
	Inventory.add_item("gift_moon_tea", 1)
	var acts: Array = gifts.build_gift_actions(m, "anna")
	check(not acts.is_empty(), "gifts: кнопки подарков Анны построены (%d)" % acts.size())
	var acts_tom: Array = gifts.build_gift_actions(m, "tom")
	check(acts_tom.is_empty(), "gifts: у Тома кнопок подарков нет")
	# И в _resident_actions Марты есть кнопка «Подарить».
	var marta_acts: Array = m._resident_actions("marta")
	var has_gift := false
	for a in marta_acts:
		if String(Dictionary(a).get("label", "")).begins_with("Вручить подарок"):
			has_gift = true
	check(has_gift, "gifts: в панели Марты есть кнопка подарка")

	# 6) Сейв подарков: доверие и лимит дня переживают save/load.
	var saved: Dictionary = gifts.save_data()
	gifts.reset_progress()
	check(gifts.get_affection("anna") == 0, "gifts: reset_progress сбросил доверие")
	gifts.load_data(saved)
	check(gifts.get_affection("anna") == 38, "gifts: load_data восстановил доверие Анны 38")
	check(gifts.get_affection("marta") == 22, "gifts: load_data восстановил доверие Марты 22")
