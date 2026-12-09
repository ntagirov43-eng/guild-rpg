extends Node
## Проба масел/зелий/свитков (заход 2026-12-07): натирание и бонусы, эликсиры,
## мана-зелья через Spells.restore_mp, свиток AoE, сейв масел, служба Эдварда.
## Запуск: godot --headless --path . res://tests/oil_probe.tscn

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
	var oil: Node = m.oil_magic
	check(oil != null, "oil: узел WeaponOilMagicSystem создан")

	# 1) Масло без оружия не применяется (снимаем стартовый меч).
	Inventory.unequip("weapon")
	Inventory.add_item("oil_venom", 1)
	check(not m.use_consumable("oil_venom"), "oil: масло без оружия не тратится")
	check(Inventory.get_count("oil_venom") == 1, "oil: масло осталось в сумке")

	# 2) Масло с оружием: бонусы урона и яда.
	Inventory.add_item("wooden_sword", 1)
	Inventory.equip("wooden_sword")
	check(m.use_consumable("oil_venom"), "oil: oil_venom применилось")
	check(Inventory.get_count("oil_venom") == 0, "oil: масло списано из сумки")
	check(oil.get_bonus_damage() == 3, "oil: бонус урона масла +3 (получено %d)" % oil.get_bonus_damage())
	var hit: Dictionary = oil.get_oil_poison_hit()
	check(not hit.is_empty() and is_equal_approx(float(hit["chance"]), 0.45),
		"oil: шанс яда масла 45%% (получено %s)" % str(hit))
	check(m.get_player_damage() >= 10 + 3, "oil: урон героя вырос с маслом (%d)" % m.get_player_damage())

	# 3) Масло с критом: бонус крита учитывается.
	Inventory.add_item("oil_silver_moon", 1)
	check(m.use_consumable("oil_silver_moon"), "oil: oil_silver_moon применилось")
	check(is_equal_approx(oil.get_bonus_crit_pct(), 0.10), "oil: бонус крита масла 10%%")

	# 4) Эликсир берсерка: урон +8, скорость атаки +15%.
	Inventory.add_item("elixir_berserk", 1)
	var dmg_before: int = m.get_player_damage()
	check(m.use_consumable("elixir_berserk"), "oil: elixir_berserk применился")
	check(oil.get_bonus_damage() == 8 + 8, "oil: урон масла+эликсира 16 (получено %d)" % oil.get_bonus_damage())
	check(m.get_player_damage() == dmg_before + 8, "oil: урон героя +8 от эликсира")
	check(m.get_attack_speed_mult() > 1.0, "oil: скорость атаки выросла (%.2f)" % m.get_attack_speed_mult())

	# 5) Мана-зелье: Spells.restore_mp работает.
	check(Spells.has_method("restore_mp"), "oil: у Spells есть публичный restore_mp")
	Spells.set("_current_mp", 5)
	Inventory.add_item("potion_mana_small", 1)
	check(m.use_consumable("potion_mana_small"), "oil: potion_mana_small применилось")
	check(Spells.get_current_mp() == Spells.get_max_mp(), "oil: мана восполнена до максимума (%d/%d)" % [Spells.get_current_mp(), Spells.get_max_mp()])

	# 6) Зелье лечения каталога: +15 HP от antidote_herb.
	m.set_player_hp(50)
	Inventory.add_item("antidote_herb", 1)
	check(m.use_consumable("antidote_herb"), "oil: antidote_herb применилось")
	check(m.player_hp == 65, "oil: antidote_herb лечит +15 HP (50 -> %d)" % m.player_hp)

	# 7) Свиток барьера: _barrier_hp выставлен.
	Inventory.add_item("scroll_seal_barrier", 1)
	check(m.use_consumable("scroll_seal_barrier"), "oil: scroll_seal_barrier применился")
	check(int(m.get("_barrier_hp")) == 65, "oil: барьер 65 HP (получено %d)" % int(m.get("_barrier_hp")))

	# 8) Сейв масел: остаток секунд переживает save/load.
	var saved: Dictionary = oil.save_data()
	check(not Dictionary(saved.get("oil", {})).is_empty(), "oil: save_data хранит активное масло")
	oil.clear_buffs()
	check(oil.get_bonus_damage() == 0, "oil: clear_buffs сбросил бонусы")
	oil.load_data(saved)
	check(oil.get_bonus_damage() == 16, "oil: load_data восстановил масло+эликсир (урон %d)" % oil.get_bonus_damage())

	# 9) Служба Эдварда: кнопки натирания и покупки строятся.
	var acts: Array = oil.build_guild_alchemy_actions(m)
	check(acts.size() == 6, "oil: у Эдварда 6 действий алхимии (получено %d)" % acts.size())
