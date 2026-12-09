extends Node
## Проба спавна новых NPC сценария (2026-12-08): NewNpcsSystem.spawn_for_zone
## по NEW_NPC_SPAWNS — интерьеры/улица Стоунфорда, восток только после story_10,
## спрайты с карты, интеракция по радиусу. Игра (main) не инстанцируется:
## используется мок с world + cell_center.
## Запуск: godot --headless --path . res://tests/scenario_spawn_probe.tscn

var _passes := 0
var _failures: Array[String] = []


class MockGame extends Node:
	var world: Node2D

	func _init() -> void:
		world = Node2D.new()

	func cell_center(cell: Vector2i) -> Vector2:
		return Vector2(cell.x * 32 + 16, cell.y * 32 + 16)


func check(cond: bool, test_name: String) -> void:
	if cond:
		_passes += 1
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


func _run() -> void:
	StoryQuests.reset()
	var game := MockGame.new()
	add_child(game)
	game.add_child(game.world)

	var sys := NewNpcsSystem.new()
	add_child(sys)

	# Спрайты на карту: все 7 существуют и непустые.
	for npc_id in ["mira", "torin", "elara", "kain", "garrick", "lyra", "veyra"]:
		var tex := NewNpcsSystem.get_map_sprite(npc_id)
		check(tex != null, "спрайт на карту: %s" % npc_id)
		if tex != null:
			check(tex.get_width() > 0 and tex.get_height() > 0, "спрайт непустой: %s" % npc_id)
	check(NewNpcsSystem.get_map_sprite("nobody") == null, "спрайт неизвестного: null")

	# Трактир: Мира (интерьерная клетка) и Каин (его indoor-клетка (6,8)).
	sys.spawn_for_zone(game, "stoneford_inn_interior")
	check(sys.is_spawned("mira"), "трактир: Мира на месте")
	check(not sys.is_spawned("torin"), "трактир: Торина нет")
	check(sys.is_spawned("kain"), "трактир: Каин на месте (indoor-клетка)")

	# Кузня и дом травницы.
	sys.spawn_for_zone(game, "stoneford_forge_interior")
	check(sys.is_spawned("torin"), "кузня: Торин на месте")
	check(not sys.is_spawned("mira"), "кузня: Миры нет")
	sys.spawn_for_zone(game, "stoneford_herb_house")
	check(sys.is_spawned("elara"), "дом травницы: Элара на месте")

	# Улица Стоунфорда: все четверо, восток закрыт.
	sys.spawn_for_zone(game, "stoneford_village")
	for npc_id in ["mira", "torin", "elara", "kain"]:
		check(sys.is_spawned(npc_id), "улица Стоунфорда: %s на месте" % npc_id)
	check(not sys.is_spawned("garrick"), "улица: Гаррика нет")

	# Восток до сдачи story_10 — пусто (гейт).
	sys.spawn_for_zone(game, "east_ashlands")
	check(not sys.is_spawned("garrick"), "гейт: Гаррика нет до story_10")
	sys.spawn_for_zone(game, "east_spire")
	check(not sys.is_spawned("lyra"), "гейт: Лиры нет до story_10")
	sys.spawn_for_zone(game, "east_sanctum")
	check(not sys.is_spawned("veyra"), "гейт: Вейры нет до story_10")

	# После сдачи story_01..10 восток открывается.
	var done: Array = []
	for i in range(1, 11):
		done.append("story_%02d" % i)
	StoryQuests.load_data({"completed": done})
	sys.spawn_for_zone(game, "east_ashlands")
	check(sys.is_spawned("garrick"), "после story_10: Гаррик на месте")
	sys.spawn_for_zone(game, "east_spire")
	check(sys.is_spawned("lyra"), "после story_10: Лира на месте")
	sys.spawn_for_zone(game, "east_sanctum")
	check(sys.is_spawned("veyra"), "после story_10: Вейра на месте")

	# Интеракция по радиусу: рядом — true, далеко — false.
	sys.spawn_for_zone(game, "stoneford_village")
	var mira_pos := Vector2(25 * 32 + 16, 22 * 32 + 16)
	check(sys.try_interact_near(game, mira_pos), "интеракция рядом с Мирой: true")
	check(not sys.try_interact_near(game, Vector2(0, 0)), "интеракция далеко: false")

	# Очистка спавна.
	sys.clear_spawned()
	check(not sys.is_spawned("mira"), "clear_spawned убирает NPC")

	StoryQuests.reset()
	sys.queue_free()
	game.queue_free()
