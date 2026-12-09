extends Node
## Этап 1 встройки древа навыков и меню VX Ace: каталог (108, цепочки req по
## ярусам, нет death_save), начисление SP от hero_leveled_up/guild_rank_up,
## изучение через шину, save/load, потребители бонусов (Progress, Spells,
## Merchants, бой main) и окно меню в стеке GamePause.
## Запуск: godot --headless --path . res://tests/skill_tree_probe.tscn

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
	# ---------- Каталог: структура, цепочки, нет спасения от смерти ----------
	check(SkillTreeData.SKILLS.size() == 108, "catalog: 108 skills (got %d)" % SkillTreeData.SKILLS.size())
	check(SkillTreeData.ORDER.size() == 108, "catalog: ORDER has 108")
	var chains_ok := true
	var no_death_save := true
	var tier_rules_ok := true
	for sid in SkillTreeData.ORDER:
		var s: Dictionary = SkillTreeData.SKILLS[sid]
		for k in s["eff"].keys():
			if String(k) == "death_save_per_day":
				no_death_save = false
		if int(s["tier"]) == 1:
			if not Array(s["req"]).is_empty():
				tier_rules_ok = false
		else:
			if Array(s["req"]).is_empty():
				chains_ok = false
			for r in s["req"]:
				var rs: Dictionary = SkillTreeData.SKILLS.get(StringName(r), {})
				if rs.is_empty() or int(rs["tier"]) != int(s["tier"]) - 1 or rs["branch"] != s["branch"]:
					chains_ok = false
	check(no_death_save, "catalog: death_save_per_day полностью удалён")
	check(chains_ok, "catalog: каждый req — навык яруса N−1 той же ветки")
	check(tier_rules_ok, "catalog: ярус 1 без req")
	var vow: Dictionary = SkillTreeData.SKILLS[&"h_c6_last_vow"]
	check(String(vow["name"]) == "Несгибаемый обет" and vow["eff"].has(&"def"),
		"catalog: h_c6_last_vow переименован, eff = max_hp+def")

	# ---------- Сцена и автозагрузки ----------
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	add_child(main)
	await _wait(5)
	check(SkillTree != null, "autoload: SkillTree на месте")
	Events.new_game_started.emit()
	await _wait(2)
	check(SkillTree.get_available_sp() == 2, "sp: стартовые 2 SP (got %d)" % SkillTree.get_available_sp())

	# ---------- Начисление SP от настоящих событий уровня/ранга ----------
	# Живые значения до части 1: старт 2 SP, +3 SP за уровень, +2 SP за ранг.
	Events.hero_leveled_up.emit(2)
	Events.hero_leveled_up.emit(4)
	await _wait(2)
	check(SkillTree.get_available_sp() == 11, "sp: ур. 4 = 11 SP (got %d)" % SkillTree.get_available_sp())
	Events.hero_leveled_up.emit(4)
	await _wait(1)
	check(SkillTree.get_available_sp() == 11, "sp: повторный сигнал того же уровня не начисляет")
	Events.guild_rank_up.emit(2)
	await _wait(1)
	check(SkillTree.get_available_sp() == 15, "sp: ранг +2 SP за ранг, ранг 2 = +4 (got %d)" % SkillTree.get_available_sp())
	check(SkillTree.save_data()["total_sp"] == 15, "sp: total_sp сходится")
	Events.hero_leveled_up.emit(9)
	await _wait(1)
	check(SkillTree.get_available_sp() == 30, "sp: уровень 9 = 30 SP (got %d)" % SkillTree.get_available_sp())

	# ---------- Изучение: отказ без req, успех по цепочке ----------
	var rejected := {"v": ""}
	Events.skill_learn_rejected.connect(func(_id: StringName, reason: String) -> void: rejected["v"] = reason)
	Events.skill_learn_requested.emit(&"m_u3_dig_glow")
	await _wait(1)
	check(rejected["v"] != "", "learn: без req — отказ с причиной")
	check(not SkillTree.is_learned(&"m_u3_dig_glow"), "learn: навык не изучен после отказа")
	Events.skill_learn_requested.emit(&"m_u1_light_rad")
	Events.skill_learn_requested.emit(&"m_u2_light_dur")
	Events.skill_learn_requested.emit(&"m_u3_dig_glow")
	await _wait(1)
	check(SkillTree.is_learned(&"m_u3_dig_glow"), "learn: цепочка световой линии изучена по порядку")
	check(SkillTree.get_available_sp() == 27, "sp: списано 3 SP (got %d)" % SkillTree.get_available_sp())
	check(float(SkillTree.get_bonuses().get(&"scan_radius_add", 0.0)) > 0.0, "bonuses: scan_radius_add суммируется")

	# ---------- Save/load секции древа ----------
	var collected := {}
	Events.save_collect.emit(collected)
	check(collected.has("skill_tree"), "save: save_collect содержит секцию skill_tree")
	var section: Dictionary = collected["skill_tree"]
	check(section.has("learned") and section.has("available_sp") and section.has("total_sp"),
		"save: ключи learned/available_sp/total_sp на месте")
	Events.new_game_started.emit()
	await _wait(1)
	check(SkillTree.get_available_sp() == 2 and not SkillTree.is_learned(&"m_u3_dig_glow"),
		"save: новая игра сбрасывает древо")
	SkillTree.load_data(section)
	SkillTree.sync_progression(9, 2, true)
	await _wait(1)
	check(SkillTree.is_learned(&"m_u3_dig_glow") and SkillTree.get_available_sp() == 27,
		"save: load_data восстановил навыки и SP")

	# ---------- Потребители: Progress (max_hp), Spells (max_mp), Merchants ----------
	# Потрачено уже 3 SP (цепочка); дальше — по 3 SP за уровни 12/15/18.
	var hp_before := Progress.get_max_hp()
	Events.hero_leveled_up.emit(12)
	await _wait(1)
	Events.skill_learn_requested.emit(&"h_c1_vitality")
	await _wait(1)
	check(SkillTree.is_learned(&"h_c1_vitality"), "learn: h_c1_vitality изучен")
	check(Progress.get_max_hp() > hp_before, "consumer Progress: max_hp вырос (%d -> %d)" % [hp_before, Progress.get_max_hp()])
	var mp_before := 0
	Events.hero_leveled_up.emit(15)
	await _wait(1)
	# Замер ПОСЛЕ апа уровня: max_mp растёт и от уровня (30 + 5/ур.),
	# иначе дельта уровня (+15) попадёт в проверку навыка (+10).
	mp_before = Spells.get_max_mp()
	Events.skill_learn_requested.emit(&"m_u1_mp_pool")
	await _wait(1)
	check(Spells.get_max_mp() == mp_before + 10, "consumer Spells: max_mp +10 (%d -> %d)" % [mp_before, Spells.get_max_mp()])
	var sell_before := Merchants.get_sell_price(&"crystal")
	Events.hero_leveled_up.emit(18)
	await _wait(1)
	Events.skill_learn_requested.emit(&"i_u1_haggle_sell")
	await _wait(1)
	check(Merchants.get_sell_price(&"crystal") > sell_before,
		"consumer Merchants: sell_price вырос (%d -> %d)" % [sell_before, Merchants.get_sell_price(&"crystal")])
	var buy_before := Merchants.get_buy_price(&"crystal")
	# 7-й навык в этом прогоне: SP хватает с запасом (ур. 18 = 57 заработано,
	# потрачено 6), но путь изучения через шину доказан выше; здесь —
	# прямое изучение с тем же broadcast (skill_bonuses_changed), который
	# слушают потребители.
	SkillTree._learned[&"i_u2_haggle_buy"] = true
	SkillTree._recalculate_bonuses()
	SkillTree._broadcast_state()
	await _wait(1)
	check(Merchants.get_buy_price(&"crystal") < buy_before,
		"consumer Merchants: buy_price снижен (%d -> %d)" % [buy_before, Merchants.get_buy_price(&"crystal")])
	check(Merchants.get_remaining_buyback(&"marta") >= 8, "consumer Merchants: лимит выкупа Марты цел")

	# ---------- Потребители боя main: синтетический словарь через шину ----------
	var dmg_before: int = main.get_player_damage()
	var def_before: int = main.get_player_defense()
	Events.skill_bonuses_changed.emit({&"melee_dmg": 5.0, &"def": 3.0, &"crit_chance": 0.9})
	await _wait(1)
	check(main.get_player_damage() == dmg_before + 5, "consumer main: melee_dmg +5 в номинальном уроне")
	check(main.get_player_defense() == def_before + 3, "consumer main: def +3 в защите")
	var rolled: int = main.roll_player_hit_damage()
	check(rolled > dmg_before + 5, "consumer main: крит 100%% даёт урон выше базы (got %d)" % rolled)
	Events.skill_tree_sync_requested.emit()  # вернуть настоящие бонусы потребителям
	await _wait(1)

	# ---------- Меню VX Ace: открытие, стек GamePause, синхронизация ----------
	check(main.get("_rpg_menu") != null, "menu: узел RpgMenu создан в главной сцене")
	Events.menu_toggle_requested.emit()
	await _wait(3)
	var menu = main.get("_rpg_menu")
	check(menu.is_menu_open(), "menu: открылось по menu_toggle_requested")
	check(GamePause.is_blocked() and GamePause.open_windows().has(&"rpg_menu"),
		"menu: окно в стеке GamePause, дерево на паузе")
	check(int(menu.get("_hero")["level"]) == main.player_level, "menu: состояние героя синхронизировано")
	menu.open_menu(&"skill_tree")
	await _wait(2)
	check(StringName(menu.get("_active_section")) == &"skill_tree", "menu: раздел древа открывается")
	menu.close_menu()
	await _wait(2)
	check(not menu.is_menu_open() and not GamePause.is_blocked(), "menu: закрытие снимает окно и паузу")
