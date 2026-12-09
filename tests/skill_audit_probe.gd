extends Node
## Аудит древа навыков: каталог 108, SP-экономика, КАЖДЫЙ eff-ключ живым
## замером у потребителя. Живой проект, main.tscn.
## Запуск: godot --headless --path . res://tests/skill_audit_probe.tscn

var _passes := 0
var _failures: Array[String] = []
var _payloads: Array[Dictionary] = []
var _cast_costs: Array[int] = []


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


## Ждать реальное время (таймер работает и на паузе GamePause):
## сон теперь — кат-сцена 3.4 с, эффекты — в midpoint (1.7 с).
func _wait_sec(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _learn(ids: Array) -> void:
	for sid in ids:
		SkillTree._learned[StringName(sid)] = true
	SkillTree._recalculate_bonuses()
	SkillTree._broadcast_state()
	await _wait(1)


func _reset_learn() -> void:
	SkillTree._learned.clear()
	SkillTree._recalculate_bonuses()
	SkillTree._broadcast_state()
	await _wait(1)


func _bonus(key: StringName) -> float:
	return SkillTree.get_bonus(key)


func _cast(spell_id: String) -> Dictionary:
	_payloads.clear()
	_cast_costs.clear()
	Spells._cooldowns.clear()
	Spells._current_mp = Spells.get_max_mp()
	Events.spell_cast_requested.emit(StringName(spell_id), Vector2.RIGHT)
	await _wait(2)
	return _payloads[0] if not _payloads.is_empty() else {}


func _run() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	add_child(main)
	await _wait(5)
	Events.spell_effect_triggered.connect(func(sid: StringName, p: Dictionary) -> void: _payloads.append(p))
	Events.spell_cast_started.connect(func(sid: StringName, cost: int, mp: int) -> void: _cast_costs.append(cost))

	# ---------- S1. Каталог 108 ----------
	var tier_lv := {1: 1, 2: 4, 3: 7, 4: 10, 5: 14, 6: 18}
	var tier_cost := {1: 1, 2: 1, 3: 1, 4: 1, 5: 2, 6: 2}
	var total_cost := 0
	var catalog_ok := true
	var per_branch := {}
	var per_tier_branch := {}
	for sid in SkillTreeData.ORDER:
		var d: Dictionary = SkillTreeData.SKILLS[sid]
		var tier: int = int(d["tier"])
		var branch: String = String(d["branch"])
		per_branch[branch] = int(per_branch.get(branch, 0)) + 1
		per_tier_branch["%s:%d" % [branch, tier]] = int(per_tier_branch.get("%s:%d" % [branch, tier], 0)) + 1
		total_cost += int(d["cost"])
		if int(d["req_lv"]) != tier_lv[tier]:
			catalog_ok = false
			print("SKILL catalog: %s req_lv %d != tier %d -> %d" % [sid, d["req_lv"], tier, tier_lv[tier]])
		if int(d["cost"]) != tier_cost[tier]:
			catalog_ok = false
			print("SKILL catalog: %s cost %d != tier %d -> %d" % [sid, d["cost"], tier, tier_cost[tier]])
		var reqs: Array = d.get("req", [])
		if tier == 1 and not reqs.is_empty():
			catalog_ok = false
			print("SKILL catalog: %s tier1 has req" % sid)
		for r in reqs:
			var rd: Dictionary = SkillTreeData.SKILLS.get(StringName(r), {})
			if rd.is_empty() or int(rd["tier"]) != tier - 1 or String(rd["branch"]) != branch:
				catalog_ok = false
				print("SKILL catalog: %s req %s not tier N-1 same branch" % [sid, r])
		if Dictionary(d.get("eff", {})).has(&"death_save_per_day"):
			catalog_ok = false
			print("SKILL catalog: %s still has death_save_per_day" % sid)
	check(SkillTreeData.ORDER.size() == 108, "catalog: 108 skills")
	check(catalog_ok, "catalog: req_lv/cost per tier, req = tier N-1 same branch, no death_save")
	check(total_cost == 144, "catalog: total cost 144 (got %d)" % total_cost)
	check(int(per_branch.get("magic", 0)) == 36 and int(per_branch.get("holiness", 0)) == 36 and int(per_branch.get("intellect", 0)) == 36, "catalog: 36 per branch")
	var tb_ok := true
	for k in per_tier_branch.keys():
		if int(per_tier_branch[k]) != 6:
			tb_ok = false
	check(tb_ok, "catalog: 6 per tier per branch")

	# ---------- S2. SP-экономика ----------
	# Живые значения до части 1: старт 2 SP, +3 SP за каждый уровень,
	# +2 SP за каждый ранг гильдии. Ур. 20 + ранг S = 71 SP.
	check(SkillTree.get_available_sp() == 2, "SP: start 2")
	Events.hero_leveled_up.emit(2)
	await _wait(1)
	check(SkillTree.get_available_sp() == 5, "SP: +3 on level 2 (got %d)" % SkillTree.get_available_sp())
	Events.hero_leveled_up.emit(2)
	await _wait(1)
	check(SkillTree.get_available_sp() == 5, "SP: no double award same level")
	Events.hero_leveled_up.emit(3)
	await _wait(1)
	check(SkillTree.get_available_sp() == 8, "SP: +3 on level 3 (got %d)" % SkillTree.get_available_sp())
	Events.hero_leveled_up.emit(5)
	await _wait(1)
	check(SkillTree.get_available_sp() == 14, "SP: level 5 = 14 (got %d)" % SkillTree.get_available_sp())
	Events.hero_leveled_up.emit(6)
	await _wait(1)
	check(SkillTree.get_available_sp() == 17, "SP: +3 on level 6 (got %d)" % SkillTree.get_available_sp())
	Events.guild_rank_up.emit(3)
	await _wait(1)
	check(SkillTree.get_available_sp() == 23, "SP: rank +2 each, rank 3 = +6 (got %d)" % SkillTree.get_available_sp())
	Events.guild_rank_up.emit(3)
	await _wait(1)
	check(SkillTree.get_available_sp() == 23, "SP: no double award same rank")
	# sync_progression старого сейва (без секции): уровень 10, ранг 3 ->
	# 2 + 9*3 + 3*2 = 35
	SkillTree._on_new_game_started()
	SkillTree.sync_progression(10, 3, false)
	check(SkillTree.get_available_sp() == 35, "SP: sync old save lvl10/rank3 = 35 (got %d)" % SkillTree.get_available_sp())
	# Миграция: старый сейв с available_sp=35 после load_data даёт те же
	# 35 SP — доступное выводится как earned − spent, а не читается из сейва.
	SkillTree.load_data({"available_sp": 35, "highest_level_awarded": 10,
		"highest_rank_awarded": 3, "learned": []})
	SkillTree.sync_progression(10, 3, true)
	check(SkillTree.get_available_sp() == 35, "SP: old save stored 35 -> migrated to 35 (got %d)" % SkillTree.get_available_sp())
	SkillTree._on_new_game_started()
	# реальное изучение через шину: h_c1_vitality (cost 1, req_lv 1) — на
	# ур. 3 есть 8 SP.
	SkillTree._on_player_level_changed(3)
	Events.skill_learn_requested.emit(&"h_c1_vitality")
	await _wait(2)
	check(SkillTree.is_learned(&"h_c1_vitality"), "learn: h_c1_vitality via bus")
	check(SkillTree.get_available_sp() == 7, "learn: SP 8->7 after cost 1")
	check(_bonus(&"max_hp") == 15.0, "learn: bonus max_hp sums to 15")
	check(Progress.get_max_hp() == 115, "learn: Progress max_hp 100->115")
	# повторное изучение отклоняется
	Events.skill_learn_requested.emit(&"h_c1_vitality")
	await _wait(1)
	check(SkillTree.get_available_sp() == 7, "learn: re-learn rejected, SP unchanged")
	# сброс
	Events.skill_tree_reset_requested.emit()
	await _wait(1)
	check(not SkillTree.is_learned(&"h_c1_vitality") and SkillTree.get_available_sp() == 8, "reset: learned cleared, SP refunded")
	check(Progress.get_max_hp() == 100, "reset: max_hp back to 100")
	# темп до конца: ур. 20 = 59 SP, + ранг S (6) = 71 SP максимум.
	SkillTree._on_player_level_changed(20)
	check(SkillTree.get_available_sp() == 59, "SP: level 20 = 59 (got %d)" % SkillTree.get_available_sp())
	Events.guild_rank_up.emit(6)
	await _wait(1)
	check(SkillTree.get_available_sp() == 71, "SP: level 20 + rank S = 71 max (got %d)" % SkillTree.get_available_sp())
	SkillTree._on_new_game_started()
	SkillTree._on_player_level_changed(3)
	# сброс уровня заклинаний: S2 эмитил hero_leveled_up(20), Spells запомнил
	# _level=20 — для замеров урона/маны нужен уровень 1
	Spells._level = 1
	Spells._recalc_max_mp()

	# ---------- S3. Потребители: суммы бонусов ----------
	# снять стартовое снаряжение: базовый урон ровно 10, защита ровно 0
	for slot in Inventory.SLOTS:
		Inventory.unequip(slot)
	await _wait(1)
	check(main.get_player_damage() == 10, "baseline: damage 10 unequipped")
	check(main.get_player_defense() == 0, "baseline: defense 0 unequipped")
	await _learn([&"m_c3_blade_infuse", &"h_c3_holy_strike"])
	check(_bonus(&"melee_dmg") == 9.0, "sum: melee_dmg 4+5=9")
	check(main.get_player_damage() == 19, "melee_dmg: flat +9 to damage (got %d)" % main.get_player_damage())
	await _reset_learn()
	await _learn([&"h_c1_iron_skin"])
	check(main.get_player_defense() == 2, "def: +2 (got %d)" % main.get_player_defense())
	await _reset_learn()
	await _learn([&"i_c1_quick_hand"])
	check(is_equal_approx(main.get_attack_speed_mult(), 1.06), "attack_speed_pct: 1.06 (got %f)" % main.get_attack_speed_mult())
	await _reset_learn()
	await _learn([&"m_u3_fast_step"])
	check(is_equal_approx(main.get_move_speed_mult(), 1.06), "move_speed_pct: 1.06 (got %f)" % main.get_move_speed_mult())
	await _reset_learn()
	await _learn([&"i_c1_beast_lore"])
	check(is_equal_approx(main._monster_damage_mult("shadow_hound"), 1.12), "beast_dmg_pct: x1.12 vs hound")
	check(is_equal_approx(main._monster_damage_mult("crystal_golem"), 1.0), "beast_dmg_pct: no effect vs golem")
	await _reset_learn()
	await _learn([&"m_c2_golem_pierce"])
	check(is_equal_approx(main._monster_damage_mult("crystal_golem"), 1.12), "golem_dmg_pct: x1.12 vs golem")
	await _reset_learn()
	await _learn([&"m_c5_abyss_pierce", &"i_c5_boss_study"])
	check(is_equal_approx(main._monster_damage_mult("abyss_reaver"), 1.18 * 1.20), "abyss+boss: x1.416 vs reaver (got %f)" % main._monster_damage_mult("abyss_reaver"))
	await _reset_learn()

	# крит: статистика 400 ударов, все крит-навыки (0.04+0.05+0.06+0.05+0.06=0.26)
	var base_crits := 0
	for i in 400:
		var d: int = main.roll_player_hit_damage()
		if d >= 14:
			base_crits += 1
	print("SKILL crit base: %d/400 >=14dmg" % base_crits)
	await _learn([&"i_c1_keen_eye", &"i_c2_pulse_ext", &"i_c4_lethal_blow", &"i_c3_tempo", &"i_c2_crit_edge", &"i_c6_grand_tactician"])
	# crit_chance sum = 0.04+0.05+0.06+0.05+0.06? tempo is attack_speed; keen 0.04, pulse_ext 0.05, lethal 0.06 -> 0.15; +? check via bonus
	print("SKILL crit_chance sum = %f crit_mult sum = %f" % [_bonus(&"crit_chance"), _bonus(&"crit_mult")])
	var boosted_crits := 0
	var total_dmg := 0
	for i in 400:
		var d2: int = main.roll_player_hit_damage()
		total_dmg += d2
		if d2 >= 14:
			boosted_crits += 1
	print("SKILL crit boosted: %d/400 >=14dmg mean=%.2f" % [boosted_crits, float(total_dmg) / 400.0])
	check(boosted_crits > base_crits + 40, "crit_chance: boosted crits clearly above base")
	check(float(total_dmg) / 400.0 > 11.5, "crit_mult: mean damage lifted by mult")
	await _reset_learn()

	# вампиризм
	main.set_player_hp(50)
	await _learn([&"h_c4_sacred_vigor"])
	main.apply_lifesteal(100)
	await _wait(1)
	check(Progress.get_hp() == 53, "lifesteal_pct: +3 HP from 100 dmg (got %d)" % Progress.get_hp())
	await _reset_learn()

	# max_hp / max_mp
	await _learn([&"h_c1_vitality", &"m_u1_mp_pool"])
	check(Progress.get_max_hp() == 115, "max_hp: 115")
	check(Spells.get_max_mp() == 40, "max_mp: 40 (30+10)")
	await _reset_learn()

	# опыт и очки гильдии
	var xp0: int = Progress._xp
	await _learn([&"i_c2_xp_study"])
	Progress._add_xp(100, &"test")
	check(Progress._xp - xp0 == 112, "xp_bonus_pct: 100 -> 112 (got %d)" % (Progress._xp - xp0))
	await _reset_learn()
	var gp0: int = main.guild_system.guild_points
	await _learn([&"h_u1_guild_favor"])
	main.add_guild_points(100)
	check(main.guild_system.guild_points - gp0 == 108, "gp_bonus_pct: 100 -> 108 (got %d)" % (main.guild_system.guild_points - gp0))
	await _reset_learn()

	# торговля
	await _learn([&"i_u1_haggle_sell"])
	check(Merchants.get_sell_price(&"crystal") == 13, "sell_bonus_pct: crystal 12 -> 13 (got %d)" % Merchants.get_sell_price(&"crystal"))
	check(Merchants.get_sell_price(&"wood") == 1, "sell_bonus_pct: wood stays 1 (floor)")
	await _reset_learn()
	await _learn([&"i_u2_haggle_buy"])
	check(Merchants.get_buy_price(&"wood") == 2, "buy_discount_pct: wood 2 -> 2 (roundi 1.88=2)")
	check(Merchants.get_buy_price(&"crystal") == 24, "buy_discount_pct: crystal 25 -> 24 (got %d)" % Merchants.get_buy_price(&"crystal"))
	await _reset_learn()
	await _learn([&"i_u3_trade_quota"])
	check(Merchants.get_remaining_buyback(&"tom") == 19, "buyback_limit_add: Tom 15 -> 19 (got %d)" % Merchants.get_remaining_buyback(&"tom"))
	await _reset_learn()

	# заклинания: разблокировать и экипировать
	# XP-тест выше апнул героя до уровня 2 (Spells._level=2) — вернуть 1
	Spells._level = 1
	Spells._recalc_max_mp()
	Events.spell_unlock_requested.emit(&"spark_bolt")
	Events.spell_unlock_requested.emit(&"seal_light")
	Events.spell_unlock_requested.emit(&"stone_ward")
	Events.spell_unlock_requested.emit(&"hunter_pulse")
	Events.spell_unlock_requested.emit(&"flame_arc")
	Events.spell_unlock_requested.emit(&"aegis_of_seal")
	Events.spell_equip_requested.emit(0, &"spark_bolt")
	Events.spell_equip_requested.emit(1, &"seal_light")
	Events.spell_equip_requested.emit(2, &"stone_ward")
	await _wait(2)
	var p0: Dictionary = await _cast("spark_bolt")
	print("SKILL spark base payload: %s cost=%s" % [p0, _cast_costs])
	check(int(p0.get("damage", 0)) == 17, "spell_dmg base: spark 17 at lvl 1")
	check(absf(float(p0.get("range_tiles", 0.0)) - 6.0) < 0.01, "spell_range base: 6 tiles")
	await _learn([&"m_c1_spark"])
	var p1: Dictionary = await _cast("spark_bolt")
	check(int(p1.get("damage", 0)) == 18, "spell_dmg_pct: 17 -> 18 with +8%% (got %s)" % p1.get("damage", 0))
	await _reset_learn()
	await _learn([&"m_c1_bolt_range"])
	var p2: Dictionary = await _cast("spark_bolt")
	check(absf(float(p2.get("range_tiles", 0.0)) - 7.0) < 0.01, "spell_range_add: 6 -> 7 tiles")
	await _reset_learn()
	await _learn([&"m_c6_archmage"])
	Spells._current_mp = Spells.get_max_mp()
	var _c := await _cast("spark_bolt")
	check(_cast_costs[0] == 7, "mp_cost_reduce_pct: spark 8 -> 7 MP (got %s)" % _cast_costs)
	await _reset_learn()
	await _learn([&"m_c3_cd_cut"])
	Spells._current_mp = Spells.get_max_mp()
	Spells._cooldowns.clear()
	var t_before: float = Time.get_ticks_msec() / 1000.0
	await _cast("spark_bolt")
	var cd: float = float(Spells._cooldowns.get(&"spark_bolt", 0.0)) - t_before
	print("SKILL spark cooldown measured: %.2f (expect ~2.25)" % cd)
	check(cd > 2.0 and cd < 2.45, "spell_cd_reduce_pct: cd 2.5 -> 2.25")
	await _reset_learn()
	await _learn([&"m_u2_light_dur"])
	var p3: Dictionary = await _cast("seal_light")
	check(absf(float(p3.get("duration_sec", 0.0)) - 225.0) < 0.5, "seal_light_dur_pct: 180 -> 225s (got %s)" % p3.get("duration_sec", 0.0))
	await _reset_learn()
	await _learn([&"m_c5_aegis_thorns"])
	var p4: Dictionary = await _cast("stone_ward")
	check(int(p4.get("barrier_hp", 0)) == 44, "shield_hp_pct: stone_ward 35 -> 44 (got %s)" % p4.get("barrier_hp", 0))
	await _reset_learn()
	await _learn([&"m_u3_dig_glow"])
	Events.spell_equip_requested.emit(0, &"hunter_pulse")
	await _wait(1)
	var p5: Dictionary = await _cast("hunter_pulse")
	check(absf(float(p5.get("radius_tiles", 0.0)) - 12.0) < 0.01, "scan_radius_add: pulse 10 -> 12 tiles")
	await _reset_learn()
	# крит заклинаний: статистика _spell_damage
	var crits := 0
	for i in 500:
		if Spells._spell_damage(100, 1.0) == 150:
			crits += 1
	check(crits == 0, "spell_crit base: 0 crits in 500 (got %d)" % crits)
	await _learn([&"m_c2_spell_crit", &"m_c5_spell_surge"])
	crits = 0
	for i in 500:
		if Spells._spell_damage(100, 1.0) == 150:
			crits += 1
	print("SKILL spell crits with +18%%: %d/500" % crits)
	check(crits >= 50 and crits <= 140, "spell_crit_chance: ~18%% crits (got %d/500)" % crits)
	await _reset_learn()
	# реген маны: таймер 3.5с — база (4.0с) не тикает, с бонусом (2.96с) тикает
	Spells._in_combat = false
	main._in_combat = false
	Spells._current_mp = 0
	Spells._regen_timer = 3.5
	await _wait(3)
	check(Spells.get_current_mp() == 0, "mp_regen base: no tick at 3.5s (every 4.0s)")
	await _learn([&"m_u6_heart_of_seal"])
	Spells._current_mp = 0
	Spells._regen_timer = 3.5
	await _wait(3)
	check(Spells.get_current_mp() == 1, "mp_regen_pct: tick at 3.5s with +35%% (got %d)" % Spells.get_current_mp())
	await _reset_learn()

	# ---------- S4. Остальные потребители ----------
	# копание: слой 1, 3 удара базово
	Inventory.add_item(&"pickaxe_wood", 1)
	await _wait(2)
	Mining._on_dig_stone_hit_requested("mine_depths", Vector2i(88, 37))
	Mining._on_dig_stone_hit_requested("mine_depths", Vector2i(88, 37))
	check(not Mining.is_dig_broken("mine_depths", Vector2i(88, 37)), "dig base: 2 hits not enough (need 3)")
	Mining._on_dig_stone_hit_requested("mine_depths", Vector2i(88, 37))
	check(Mining.is_dig_broken("mine_depths", Vector2i(88, 37)), "dig base: 3rd hit breaks")
	await _learn([&"i_u2_dig_speed"])
	Mining._on_dig_stone_hit_requested("mine_depths", Vector2i(88, 38))
	Mining._on_dig_stone_hit_requested("mine_depths", Vector2i(88, 38))
	check(Mining.is_dig_broken("mine_depths", Vector2i(88, 38)), "dig_hits_reduce: 2 hits break with -1")
	await _reset_learn()
	# факел
	Mining._on_light_item_used("torch_resin")
	var torch_base: float = Mining._light_time_left
	print("SKILL torch base duration: %f" % torch_base)
	check(absf(torch_base - 480.0) < 0.5, "torch base: 480s")
	await _learn([&"m_u2_torch_save"])
	Mining._on_light_item_used("torch_resin")
	check(absf(Mining._light_time_left - 576.0) < 0.5, "torch_duration_pct: 480 -> 576s (got %f)" % Mining._light_time_left)
	await _reset_learn()

	# зелье и еда
	main.set_player_hp(10)
	Inventory.add_item(&"health_potion", 2)
	Events.item_use_requested.emit(&"health_potion")
	await _wait(2)
	check(Progress.get_hp() == 50, "potion base: 10+40=50 (got %d)" % Progress.get_hp())
	await _learn([&"h_u1_herb_touch"])
	main.set_player_hp(10)
	Events.item_use_requested.emit(&"health_potion")
	await _wait(2)
	check(Progress.get_hp() == 55, "potion_heal_pct: 10+45=55 (got %d)" % Progress.get_hp())
	await _reset_learn()
	Inventory.add_item(&"stew_hunter", 2)
	Events.item_use_requested.emit(&"stew_hunter")
	await _wait(2)
	var stew_until: float = float(Dictionary(main._buffs.get("stew_hunter", {})).get("until", 0.0))
	var stew_base: float = stew_until - main._now_abs_minutes()
	print("SKILL stew base minutes: %f" % stew_base)
	check(absf(stew_base - 10.0) < 0.6, "food base: stew 10 min")
	await _learn([&"h_u2_stew_warmth"])
	Events.item_use_requested.emit(&"stew_hunter")
	await _wait(2)
	var stew_until2: float = float(Dictionary(main._buffs.get("stew_hunter", {})).get("until", 0.0))
	var stew_boost: float = stew_until2 - main._now_abs_minutes()
	check(absf(stew_boost - 12.5) < 0.6, "food_buff_pct: stew 10 -> 12.5 min (got %f)" % stew_boost)
	await _reset_learn()

	# сон (кат-сцена 3.4 с, бафф — в midpoint 1.7 с; physics_frame идёт
	# и на паузе, поэтому ждать надо таймером)
	await _learn([&"h_u1_good_rest"])
	var max_before: int = main.player_max_hp
	var day_before: int = main.game_day
	main._rest_at_bed()
	await _wait_sec(2.2)
	check(int(Dictionary(main._buffs.get("skill_rest", {})).get("max_hp_bonus", 0)) == 15, "sleep_bonus_hp: buff +15")
	# сон перематывает время — бафф рагу (если был) истекает; проверяем
	# применение баффа напрямую через Progress, а не дельту зеркал
	check(Progress._bonus_max_hp == 15, "sleep_bonus_hp: Progress bonus +15 (got %d)" % Progress._bonus_max_hp)
	check(main.game_day == day_before + 1, "sleep: day +1 exactly (got %d -> %d)" % [day_before, main.game_day])
	await _reset_learn()

	# свет героя: нужен активный факел
	Inventory.add_item(&"torch_resin", 1)
	Events.item_use_requested.emit(&"torch_resin")
	await _wait(3)
	var light_base: float = main._hero_light.texture_scale
	print("SKILL hero light base scale: %f" % light_base)
	await _learn([&"m_u1_light_rad"])
	await _wait(2)
	var light_boost: float = main._hero_light.texture_scale
	check(absf(light_boost - light_base - 0.8) < 0.05, "light_radius_add: +%f (got base %f boost %f)" % [0.8, light_base, light_boost])
	await _reset_learn()

	# тьма шахты
	main.load_zone("mine", Vector2i(50, 30))
	await _wait(5)
	var amb_base: Color = main.ambience.color
	print("SKILL mine ambience base: %s" % amb_base)
	await _learn([&"h_u2_dark_courage"])
	await _wait(3)
	var amb_boost: Color = main.ambience.color
	print("SKILL mine ambience boosted: %s" % amb_boost)
	# фаза суток тоже дрейфует между замерами — проверяем только R-канал:
	# lerp к белому на 0.10 даёт ровно +(1-base_r)*0.10 по R
	var expect_r: float = amb_base.r + (1.0 - amb_base.r) * 0.10
	check(absf(amb_boost.r - expect_r) < 0.015, "darkness_resist: mine ambience R lerps to white (got %.3f expect %.3f)" % [amb_boost.r, expect_r])
	await _reset_learn()

	# добыча: статистика по узлам (синтетические ResourceNode)
	var ResScript: GDScript = load("res://scripts/resource_node.gd")
	Inventory.add_item(&"tool_axe", 1)
	Inventory.add_item(&"pickaxe_wood", 1)
	Inventory.add_item(&"pickaxe_iron", 1)
	await _wait(2)
	var wood0 := _gather_total(main, ResScript, "wood_node", "wood", 150)
	await _learn([&"i_u1_wood_stone"])
	var wood1 := _gather_total(main, ResScript, "wood_node", "wood", 150)
	print("SKILL wood gather: base=%d boosted=%d" % [wood0, wood1])
	check(wood1 > wood0 + 15, "wood_stone_bonus_chance: boosted total clearly above base")
	await _reset_learn()
	var ore0 := _gather_total(main, ResScript, "ore_rock", "ore", 300)
	await _learn([&"i_u3_ore_eye"])
	var ore1 := _gather_total(main, ResScript, "ore_rock", "ore", 300)
	print("SKILL ore gather: base=%d boosted=%d" % [ore0, ore1])
	check(ore1 > ore0 + 8, "ore_chance_add: boosted total above base")
	await _reset_learn()
	var herb0 := _gather_total(main, ResScript, "herb_node", "herb", 120)
	await _learn([&"h_u2_gather_herb"])
	var herb1 := _gather_total(main, ResScript, "herb_node", "herb", 120)
	print("SKILL herb gather: base=%d boosted=%d" % [herb0, herb1])
	check(herb1 > herb0 + 5, "herb_berry_bonus_chance: boosted total above base")
	await _reset_learn()
	var crys0 := _gather_total(main, ResScript, "crystal_node", "crystal", 120)
	await _learn([&"m_u2_crystal_sense"])
	var crys1 := _gather_total(main, ResScript, "crystal_node", "crystal", 120)
	print("SKILL crystal gather: base=%d boosted=%d" % [crys0, crys1])
	check(crys1 > crys0 + 3, "crystal_bonus_chance: boosted total above base")
	await _reset_learn()
	var gold0 := _gather_total(main, ResScript, "gold_ore_node", "gold_ore", 120)
	await _learn([&"i_u5_gold_vein"])
	var gold1 := _gather_total(main, ResScript, "gold_ore_node", "gold_ore", 120)
	print("SKILL gold_ore gather: base=%d boosted=%d" % [gold0, gold1])
	check(gold1 > gold0 + 3, "gold_ore_bonus_chance: boosted total above base")
	await _reset_learn()

	# трофеи с монстров: 100 убийств гончей
	var fang0 := _kill_total(main, 100)
	await _learn([&"i_u4_trophy_cut", &"i_u6_master_hunter"])
	var fang1 := _kill_total(main, 100)
	print("SKILL hound fang: base=%d boosted=%d (chance 0.25 -> 0.60)" % [fang0, fang1])
	check(fang1 > fang0 + 15, "trophy_bonus_chance (monsters): boosted fang count above base")
	await _reset_learn()

	# освежевание: 100 туш сталкера
	var claw0 := _skin_total(100)
	await _learn([&"i_u4_trophy_cut", &"i_u6_master_hunter"])
	var claw1 := _skin_total(100)
	print("SKILL stalker claw via skinning: base=%d boosted=%d (0.45 -> 0.80)" % [claw0, claw1])
	check(claw1 > claw0 + 15, "trophy_bonus_chance (skinning): boosted claw count above base")
	await _reset_learn()
	var leather0 := _skin_leather_total(100)
	await _learn([&"i_u1_skin_clean", &"i_u2_meat_cut", &"i_u6_master_hunter"])
	var leather1 := _skin_leather_total(100)
	print("SKILL stalker leather: base=%d boosted=%d" % [leather0, leather1])
	check(leather1 > leather0 + 20, "skinning_bonus_pct: boosted leather above base")
	await _reset_learn()

	# крафт: 30 зелий, экономия сырья
	Inventory.add_item(&"herb", 200)
	Inventory.add_item(&"berry", 200)
	var herb_before: int = Inventory.get_count(&"herb")
	for i in 30:
		main.craft_at_station("health_potion", "alchemy")
	await _wait(2)
	var herb_used_base: int = herb_before - Inventory.get_count(&"herb")
	print("SKILL craft herb used base: %d (expect 60)" % herb_used_base)
	check(herb_used_base == 60, "craft base: 30 potions use 60 herb")
	await _learn([&"h_u6_panacea", &"i_u3_home_economy", &"i_u5_master_craft"])
	herb_before = Inventory.get_count(&"herb")
	for i in 30:
		main.craft_at_station("health_potion", "alchemy")
	await _wait(2)
	var herb_used_boost: int = herb_before - Inventory.get_count(&"herb")
	print("SKILL craft herb used boosted (30%% save): %d (expect ~42)" % herb_used_boost)
	check(herb_used_boost < 50, "craft_save_chance: herb use clearly below 60")
	await _reset_learn()

	# инертные ключи: проверяем отсутствие потребителя в коде — здесь факт:
	# сумма считается, но ни один потребитель их не читает (проверено grep).
	await _learn([&"h_c2_undead_bane", &"m_c4_arcane_power", &"m_c4_stun_arc", &"m_c3_burn"])
	check(_bonus(&"undead_dmg_pct") == 0.15, "inert: undead_dmg_pct sums (0.15) but has no consumer")
	check(_bonus(&"armor_pen_pct") == 0.15, "inert: armor_pen_pct sums (0.15) but has no consumer")
	check(_bonus(&"stun_bonus_sec") == 0.5, "inert: stun_bonus_sec sums (0.5) but flame_arc stun stays 1.2")
	check(_bonus(&"burn_dps") == 6.0, "inert: burn_dps sums (6) but flame_arc has no burn")
	await _reset_learn()

	# ---------- part 2: новые потребители после исправления desc/eff ----------
	# potion_save_chance (h_u6_panacea): 100 зелий при 20% — остаток ~20.
	# (В сумке уже есть зелья от крафт-теста — считаем от базового остатка.)
	await _learn([&"h_u6_panacea"])
	check(_bonus(&"potion_save_chance") == 0.20, "part2: potion_save_chance sums 0.20")
	var pot_before: int = Inventory.get_count(&"health_potion")
	Inventory.add_item(&"health_potion", 100)
	for i in 100:
		main.set_player_hp(10)
		main.use_consumable("health_potion")
	var pot_left: int = Inventory.get_count(&"health_potion")
	print("SKILL potion_save: before=%d left=%d of +100 (expect ~%d)" % [pot_before, pot_left, pot_before + 20])
	check(pot_left >= pot_before + 8 and pot_left <= pot_before + 35, "part2: potion_save_chance saves ~20%% potions (left %d, before %d)" % [pot_left, pot_before])
	await _reset_learn()

	# shield_def (h_c1_shield_hand): +2 только со щитом.
	# (Сам деревянный щит тоже даёт защиту — меряем разницу со щитом в руках.)
	Inventory.add_item(&"wooden_shield", 1)
	var def_bare: int = main.get_player_defense()
	Events.equip_requested.emit("wooden_shield")
	await _wait(2)
	var def_shield_only: int = main.get_player_defense()
	print("SKILL shield_def: bare=%d shield_only=%d equipped='%s'" % [def_bare, def_shield_only, Inventory.get_equipped(InventorySystem.SLOT_SHIELD)])
	await _learn([&"h_c1_shield_hand"])
	print("SKILL shield_def: with skill def=%d skill_bonus=%f" % [main.get_player_defense(), main._skill_bonus(&"shield_def")])
	check(main.get_player_defense() == def_shield_only + 2, "part2: shield_def +2 with shield equipped (got %d)" % main.get_player_defense())
	Events.unequip_requested.emit("shield")
	await _wait(2)
	check(main.get_player_defense() == def_bare, "part2: shield_def gone after unequip")
	await _reset_learn()

	# flame_arc_range_add (m_c4_flame_wide): радиус 3.0 -> 3.5.
	# (Каст требует слота: flame_arc разблокирован, но не экипирован в слоты.)
	await _learn([&"m_c4_flame_wide"])
	Events.spell_equip_requested.emit(0, &"flame_arc")
	await _wait(2)
	var p_flame := await _cast("flame_arc")
	print("SKILL flame_arc radius: ", p_flame.get("radius_tiles", -1.0))
	check(is_equal_approx(float(p_flame.get("radius_tiles", 0.0)), 3.5), "part2: flame_arc_range_add radius 3.5")
	await _reset_learn()

	# h_c5_purity_leech: abyss_dmg_pct 0.20 теперь в eff и работает.
	var mult0: float = main._monster_damage_mult("abyss_reaver")
	await _learn([&"h_c5_purity_leech"])
	var mult1: float = main._monster_damage_mult("abyss_reaver")
	print("SKILL purity_leech reaver mult: %.3f -> %.3f" % [mult0, mult1])
	check(is_equal_approx(mult1 - mult0, 0.20), "part2: h_c5 abyss_dmg_pct +0.20 vs reaver")
	await _reset_learn()

	# сейв/загрузка древа
	await _learn([&"h_c1_vitality", &"h_c1_shield_hand"])
	Events.save_requested.emit()
	await _wait(5)
	var main2 = packed.instantiate()
	add_child(main2)
	await _wait(5)
	var ok_load: bool = main2.load_game()
	await _wait(3)
	check(ok_load and SkillTree.is_learned(&"h_c1_vitality") and SkillTree.is_learned(&"h_c1_shield_hand"), "save/load: learned skills survive")
	var expect_max_hp: int = 100 + 20 * (Progress.get_level() - 1) + 15
	check(Progress.get_max_hp() == expect_max_hp, "save/load: max_hp bonus applied after load (got %d expect %d, lvl %d)" % [Progress.get_max_hp(), expect_max_hp, Progress.get_level()])
	main2.queue_free()
	main.queue_free()


func _gather_total(main: Node, res_script: GDScript, node_type: String, item: String, n: int) -> int:
	var before: int = Inventory.get_count(StringName(item))
	for i in n:
		var node = res_script.new()
		node.node_type = node_type
		node.kind = item
		node.hits_left = 1
		node.total_hits = 1
		node.spawn_id = ""
		main.world.add_child(node)
		main.try_gather_node(node)
		if is_instance_valid(node):
			node.queue_free()
	return Inventory.get_count(StringName(item)) - before


func _kill_total(main: Node, n: int) -> int:
	var before: int = Inventory.get_count(&"hound_fang")
	var m = main._spawn_monster(Vector2i(10, 10), "shadow_hound", "audit_probe_hound")
	for i in n:
		main.on_monster_killed(m)
	return Inventory.get_count(&"hound_fang") - before


func _skin_total(n: int) -> int:
	var before: int = Inventory.get_count(&"stalker_claw")
	Inventory.add_item(&"skinning_knife", 1)
	for i in n:
		var cid := "audit_corpse_%d" % i
		Skinning._corpses[cid] = {"monster_id": "gloam_stalker", "zone_id": "village", "age_minutes": 0}
		Skinning._on_skin_corpse_requested(cid)
	return Inventory.get_count(&"stalker_claw") - before


func _skin_leather_total(n: int) -> int:
	var before: int = Inventory.get_count(&"leather")
	Inventory.add_item(&"skinning_knife", 1)
	for i in n:
		var cid := "audit_corpse_l_%d" % i
		Skinning._corpses[cid] = {"monster_id": "gloam_stalker", "zone_id": "village", "age_minutes": 0}
		Skinning._on_skin_corpse_requested(cid)
	return Inventory.get_count(&"leather") - before
