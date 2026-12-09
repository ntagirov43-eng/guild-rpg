extends Node
## Проба молитвы v2 (заход 2026-12-07): узел на игроке, гейт при открытом
## окне, награда +25 HP + вещь, телепорт внутри границ зоны, перенос отката.
## Запуск: godot --headless --path . res://tests/prayer_probe.tscn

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


func _prayer_of(m: Node) -> Node:
	if m.player == null:
		return null
	return m.player.get_node_or_null("Prayer")


func _run() -> void:
	var m := _spawn_main()
	await _wait(5)
	var prayer: Node = _prayer_of(m)
	check(prayer != null, "prayer: узел Prayer есть на игроке")
	if prayer == null:
		return
	check(not prayer.item_pool.is_empty(), "prayer: Item Pool заполнен (%d)" % prayer.item_pool.size())
	var bad_pool: Array[String] = []
	for iid in prayer.item_pool:
		if Inventory.get_item_info(String(iid)).is_empty():
			bad_pool.append(String(iid))
	check(bad_pool.is_empty(), "prayer: все id пула существуют (%s)" % str(bad_pool))
	check(prayer.teleport_bounds == m.current_bounds, "prayer: границы телепорта = границы зоны")

	# 1) Гейт: титульный экран открыт — молитва не начинается.
	prayer.start_prayer()
	check(not prayer._praying, "prayer: гейт блокирует молитву на титуле")
	m._close_title()
	await _wait(2)

	# 2) Полный цикл: ускоренная молитва 0.05 с -> +25 HP, вещь, телепорт.
	m.set_player_hp(50)
	prayer.prayer_time = 0.05
	prayer.cooldown = 5.0
	var pos_before: Vector2 = m.player.global_position
	var bag_before := Inventory.get_bag().duplicate()
	prayer.start_prayer()
	check(prayer._praying, "prayer: молитва началась")
	await _wait_sec(0.5)
	check(not prayer._praying, "prayer: молитва завершилась")
	check(m.player_hp == 75, "prayer: награда +25 HP (50 -> %d)" % m.player_hp)
	var got_item := false
	for iid in prayer.item_pool:
		if int(Inventory.get_bag().get(String(iid), 0)) > int(bag_before.get(String(iid), 0)):
			got_item = true
	check(got_item, "prayer: вещь из пула выдана в сумку")
	var cell: Vector2i = m.ground.local_to_map(m.player.global_position)
	check(m.current_bounds.has_point(cell), "prayer: телепорт внутри границ зоны (клетка %s)" % str(cell))
	check(m.player.global_position.distance_to(pos_before) > 64.0, "prayer: игрок перенесён (дистанция %.0f)" % m.player.global_position.distance_to(pos_before))
	check(prayer.get_cooldown_left() > 0.0, "prayer: откат запущен (%.1f с)" % prayer.get_cooldown_left())

	# 3) Во время отката молитва не начинается.
	prayer.start_prayer()
	check(not prayer._praying, "prayer: откат блокирует повторную молитву")

	# 4) Откат переносится при смене зоны (игрок пересоздаётся).
	var cd_before: float = prayer.get_cooldown_left()
	m.load_zone("forest", Vector2i(48, 36))
	await _wait(3)
	var prayer2: Node = _prayer_of(m)
	check(prayer2 != null, "prayer: узел Prayer есть после смены зоны")
	if prayer2 != null:
		check(prayer2.get_cooldown_left() > 0.0 and prayer2.get_cooldown_left() <= cd_before,
			"prayer: откат перенесён между зонами (%.1f с)" % prayer2.get_cooldown_left())

	# 5) Отмена при ударе: молитва прерывается.
	prayer2.set_cooldown_left(0.0)
	prayer2.prayer_time = 5.0
	prayer2.start_prayer()
	check(prayer2._praying, "prayer: вторая молитва началась")
	m.player.take_damage(5, Vector2.ZERO)
	await _wait(2)
	check(not prayer2._praying, "prayer: удар отменил молитву")
