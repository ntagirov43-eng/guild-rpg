extends Node
## Проба решения пользователя 2026-12-09: при новой игре достижения
## ОСТАЮТСЯ, не сбрасываются. main._reset_autoloads_for_new_game больше
## не вызывает Achievements.load_data({}); load_game по-прежнему грузит
## достижения из сейва (через load_data с данными).
## Запуск: godot --headless --path . res://tests/achievements_new_game_probe.tscn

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
	var packed: PackedScene = load("res://scenes/main.tscn")
	var m = packed.instantiate()
	add_child(m)
	await _wait(5)

	# Сеем состояние достижений, как будто игрок уже что-то открыл.
	Achievements.load_data({
		"unlocked": ["first_blood"],
		"total_kills": 5,
		"total_gold_earned": 1234,
		"visited_world_zones": ["village"],
	})
	check(Achievements.is_unlocked("first_blood"), "ach: first_blood открыт до новой игры")
	check(int(Achievements.save_data().get("total_kills", 0)) == 5, "ach: total_kills 5 до новой игры")

	# Новая игра: сброс автолоадов, как при старте новой игры.
	m._reset_autoloads_for_new_game()
	await _wait(2)

	# Достижения и счётчики должны пережить сброс.
	check(Achievements.is_unlocked("first_blood"), "ach: first_blood СОХРАНЁН после новой игры")
	var saved: Dictionary = Achievements.save_data()
	check(int(saved.get("total_kills", 0)) == 5, "ach: total_kills 5 после новой игры")
	check(int(saved.get("total_gold_earned", 0)) == 1234, "ach: total_gold_earned 1234 после новой игры")
	check((saved.get("visited_world_zones", []) as Array).has("village"), "ach: visited village сохранён после новой игры")

	# Загрузка из сейва по-прежнему работает (замена состояния).
	Achievements.load_data({"unlocked": ["hunter_50"], "total_kills": 60})
	check(Achievements.is_unlocked("hunter_50"), "ach: load_data из сейва открывает hunter_50")
	check(not Achievements.is_unlocked("first_blood"), "ach: load_data из сейва заменяет состояние")
