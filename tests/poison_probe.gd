extends Node
## Проба яда (заход 2026-12-07): наложение/тики/снятие на герое и монстре,
## сопротивление из брони+улучшений, текст статуса в HUD-строке, газ шахты.
## Запуск: godot --headless --path . res://tests/poison_probe.tscn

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
	var m := _spawn_main()
	await _wait(5)
	var ps: Node = m.poison_system
	check(ps != null, "poison: узел PoisonSystem создан")

	# 1) Яд на герое: наложение, тики снимают HP, текст статуса непустой.
	var hp_before: int = m.player_hp
	check(ps.apply_poison_to_hero(4.0, 6.0, 1, "проба"), "poison: apply_poison_to_hero вернул true")
	check(ps.is_hero_poisoned(), "poison: герой отравлен")
	check(String(ps.get_hero_status_text()) != "", "poison: текст статуса непустой: %s" % ps.get_hero_status_text())
	await _wait_sec(1.2)
	check(m.player_hp < hp_before, "poison: тики сняли HP (%d -> %d)" % [hp_before, m.player_hp])
	# Строка статусов героя содержит яд (через player.get_active_status_labels).
	var labels: Array[String] = m.player.get_active_status_labels()
	var has_poison := false
	for l in labels:
		if "Отравлен" in l:
			has_poison = true
	check(has_poison, "poison: яд есть в строке статусов героя (%s)" % str(labels))

	# 2) Противоядие: трава снимает 1 стак, эликсир — всё.
	ps.apply_poison_to_hero(4.0, 6.0, 2, "проба")
	check(int(ps.get_hero_poison_info().get("stacks", 0)) == 3, "poison: стаки складываются до 3")
	ps.cure_hero(1, &"test")
	check(int(ps.get_hero_poison_info().get("stacks", 0)) == 2, "poison: cure_hero(1) снял 1 стак")
	ps.cure_hero(-1, &"test")
	check(not ps.is_hero_poisoned(), "poison: cure_hero(-1) снял яд полностью")

	# 3) Сопротивление: базово 0, с бронёй каталога > 0.
	check(is_equal_approx(m._hero_poison_resist(), 0.0), "poison: базовое сопротивление 0")
	Inventory.add_item("arm_herb_mask", 1)
	Inventory.equip("arm_herb_mask")
	var resist: float = m._hero_poison_resist()
	check(resist > 0.0 and resist <= PoisonSystem.MAX_RESIST, "poison: сопротивление с маской травника %.2f" % resist)
	Inventory.unequip("helmet")

	# 4) Яд на монстре: наложение и тики урона.
	m.load_zone("hound_forest", Vector2i(48, 36))
	await _wait(3)
	var monster: Node = null
	for n in m.get_tree().get_nodes_in_group("monsters"):
		monster = n
		break
	check(monster != null, "poison: монстр в лесу гончих найден")
	if monster != null:
		var mhp: int = int(monster.get("hp"))
		check(ps.apply_poison_to_monster(monster, 4.0, 5.0, 1), "poison: apply_poison_to_monster вернул true")
		await _wait_sec(1.2)
		check(int(monster.get("hp")) < mhp, "poison: тики сняли HP монстра (%d -> %d)" % [mhp, int(monster.get("hp"))])

	# 5) Смена зоны чистит яд монстров, но не яд героя.
	check(ps.apply_poison_to_hero(4.0, 6.0, 1, "проба"), "poison: яд героя перед сменой зоны")
	m.load_zone("village", Vector2i(26, 50))
	await _wait(3)
	check(ps.is_hero_poisoned(), "poison: яд героя пережил смену зоны")
	ps.cure_hero(-1, &"test")
