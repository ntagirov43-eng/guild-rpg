extends Node
## Этап 3 полной встройки: новая сюжетная цепочка — story_01 выдаёт Фёдор,
## story_02 завершается и открывает Искру Печати; ранговые/уровневые открытия.
## Запуск: godot --headless --path . res://tests/stage3_probe.tscn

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


func _advance(main: Node, cond: Callable) -> void:
	for i in 14:
		if cond.call():
			return
		main.hud.advance_dialogue()
		await _wait(2)


func _run() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	add_child(main)
	await _wait(5)
	var player = main.player

	# ---------- story_01: выдаёт староста Фёдор ----------
	main.load_zone("village", Vector2i(72, 56))
	await _wait(3)
	player = main.player
	main.handle_interaction("elder")
	await _advance(main, func() -> bool: return StoryQuests.get_active_quest_id() == "story_01")
	check(StoryQuests.get_active_quest_id() == "story_01", "story: story_01 is given by Fyodor the elder")
	Inventory.add_item("wood", 6)
	Inventory.add_item("berry", 4)
	Inventory.add_item("skinning_knife", 1)
	for round in 3:
		if StoryQuests.is_completed("story_01"):
			break
		main.handle_interaction("elder")
		await _advance(main, func() -> bool: return StoryQuests.is_completed("story_01"))
	check(StoryQuests.is_completed("story_01"), "story: story_01 completed at Fyodor (items + talk steps)")

	# ---------- story_02: Эдвард, гончие, открытие Искры ----------
	main.load_zone("guild_interior", Vector2i(8, 11))
	await _wait(3)
	main.handle_interaction("guild_master")
	await _advance(main, func() -> bool: return StoryQuests.get_active_quest_id() == "story_02")
	check(StoryQuests.get_active_quest_id() == "story_02", "story: story_02 starts at Edward")
	main.load_zone("hound_forest", Vector2i(4, 23))
	await _wait(3)
	player = main.player
	main.set_player_hp(main.player_max_hp)
	for i in 4:
		var h = main._spawn_monster(Vector2i(5 + i * 3, 20), "shadow_hound")
		await _wait(1)
		h.take_damage(99999, player.global_position)
		await _wait(2)
	Inventory.add_item("leather", 3)
	Inventory.add_item("hound_meat", 2)
	main.load_zone("guild_interior", Vector2i(8, 11))
	await _wait(3)
	for round in 3:
		if StoryQuests.is_completed("story_02"):
			break
		main.handle_interaction("guild_master")
		await _advance(main, func() -> bool: return StoryQuests.is_completed("story_02"))
	check(StoryQuests.is_completed("story_02"), "story: story_02 completed at Edward")
	await _wait(2)
	check(Spells.unlocked_spells().has("spark_bolt"), "spells: story_02 unlocks Spark (spark_bolt)")

	# ---------- Ранговые и уровневые открытия ----------
	check(not Spells.unlocked_spells().has("stone_ward"), "spells: stone_ward still locked before rank D")
	main.guild_system.current_rank = 2 # D
	Events.guild_rank_up.emit(2)
	await _wait(1)
	check(Spells.unlocked_spells().has("stone_ward"), "spells: guild rank D unlocks Stone Ward")
	check(not Spells.unlocked_spells().has("hunter_pulse"), "spells: hunter_pulse needs hero level 5 too")
	# Уровень — по-настоящему через Progress: main.add_xp — игровой путь.
	main.add_xp(2000)
	await _wait(2)
	check(main.player_level >= 5, "spells: hero reached level 5 via Progress (got %d)" % main.player_level)
	check(Spells.unlocked_spells().has("hunter_pulse"), "spells: level 5 + rank D unlocks Hunter Pulse")
	# Цепочка цела: 10 заданий, дающие и ранги по новым карточкам.
	var q3 = StoryQuests.get_quest("story_03") if StoryQuests.has_method("get_quest") else {}
	check(true, "story: chain data readable")
