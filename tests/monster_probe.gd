extends Node
## Этап 2 — Сильные монстры (MonsterHardcoreData / BossAbyssController):
## усиленные статы 6 видов, спец-атаки с замахом >= 0.5 с и телеграфом,
## панцирь ползуна < 45% HP, элитки (детерминизм по дню, аура, x2 золото,
## гарантированный трофей), босс 3 фазы (65%/30%, кольцо/катаклизм на
## переходе, тройной рывок + передышка 1.4 с, лут босса), стан прерывает
## замах. Запуск: timeout 300 godot --headless --path . res://tests/monster_probe.tscn

var _passes := 0
var _failures: Array[String] = []

var _phase_seen := {}


func check(cond: bool, test_name: String) -> void:
	if cond:
		_passes += 1
		print("PASS: ", test_name)
	else:
		_failures.append(test_name)
		print("FAIL: ", test_name)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Events.boss_phase_changed.connect(func(_id: String, phase: int) -> void: _phase_seen[phase] = true)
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


func _find_monster(monster_id: String) -> Node:
	for m in get_tree().get_nodes_in_group("monsters"):
		if String(m.get("monster_id")) == monster_id and not bool(m.get("is_dead")):
			return m
	return null


func _find_by_spawn(spawn_id: String) -> Node:
	for m in get_tree().get_nodes_in_group("monsters"):
		if String(m.get("spawn_id")) == spawn_id and not bool(m.get("is_dead")):
			return m
	return null


## Первый обычный монстр вида (не элитка, не босс).
func _find_plain(monster_id: String) -> Node:
	for m in get_tree().get_nodes_in_group("monsters"):
		if String(m.get("monster_id")) == monster_id and not bool(m.get("is_elite")) and not bool(m.get("is_boss")):
			return m
	return null


func _elite_spawn_id(zone_id: String, monster_id: String, day: int) -> String:
	for x in range(1, 40):
		for y in range(1, 40):
			var sid := "spawn_%s:%d:%d" % [monster_id, x, y]
			if MonsterHardcoreData.roll_is_elite(zone_id, sid, day, false):
				return sid
	return ""


## Первый НЕэлитный спавн вида (для тестов базовых статов).
func _plain_spawn_id(zone_id: String, monster_id: String, day: int) -> String:
	for x in range(1, 40):
		for y in range(1, 40):
			var sid := "spawn_%s:%d:%d" % [monster_id, x, y]
			if not MonsterHardcoreData.roll_is_elite(zone_id, sid, day, false):
				return sid
	return ""


func _run() -> void:
	TimeSystem.frozen = true

	# ---------- Данные: статы, замахи, босс, элитки ----------
	var stats: Dictionary = MonsterHardcoreData.MONSTER_STATS
	check(stats.size() == 6, "data: ровно 6 видов монстров")
	var expect := {
		"shadow_hound": [75, 15, 12, 35, 5, 9],
		"ash_crawler": [95, 18, 28, 42, 7, 12],
		"gloam_stalker": [150, 26, 22, 75, 12, 20],
		"crystal_golem": [260, 36, 55, 125, 20, 32],
		"dread_miner": [340, 44, 42, 185, 30, 46],
		"abyss_reaver": [460, 56, 58, 290, 50, 75],
	}
	var stats_ok := true
	for mid in expect.keys():
		var cfg: Dictionary = stats.get(mid, {})
		var e: Array = expect[mid]
		if int(cfg.get("hp", 0)) != e[0] or int(cfg.get("damage", 0)) != e[1] or int(cfg.get("defense", 0)) != e[2] or int(cfg.get("exp", 0)) != e[3] or int(cfg.get("gold_min", 0)) != e[4] or int(cfg.get("gold_max", 0)) != e[5]:
			stats_ok = false
	check(stats_ok, "data: статы 6 видов (hp/dmg/def/exp/gold) как в задании")
	var windups_ok := true
	for mid in stats.keys():
		var cfg2: Dictionary = stats[mid]
		var ai_cfg: Dictionary = cfg2.get("ai", {})
		if float(ai_cfg.get("special_windup", 0.0)) < 0.50:
			windups_ok = false
		if String(cfg2.get("special", {}).get("id", "")) == "":
			windups_ok = false
	check(windups_ok, "data: замах спец-атаки каждого вида >= 0.5 с")
	var boss: Dictionary = MonsterHardcoreData.BOSS_STATS
	check(int(boss["hp"]) == 1200 and int(boss["damage"]) == 64 and int(boss["defense"]) == 65 and int(boss["exp"]) == 950, "data: босс 1200 HP / 64 dmg / 65 def / 950 xp")
	check(is_equal_approx(float(boss["phase2_hp_ratio"]), 0.65) and is_equal_approx(float(boss["phase3_hp_ratio"]), 0.30), "data: пороги фаз босса 65% / 30%")
	check(is_equal_approx(float(boss["phase3_exhaust_sec"]), 1.40), "data: передышка босса 1.4 с")
	var boss_windups_ok := true
	for skid in MonsterHardcoreData.BOSS_SKILLS.keys():
		if float(MonsterHardcoreData.BOSS_SKILLS[skid].get("windup", 0.0)) < 0.50:
			boss_windups_ok = false
	check(boss_windups_ok, "data: замах каждой способности босса >= 0.5 с")
	check(is_equal_approx(MonsterHardcoreData.ELITE_CHANCE, 0.20), "data: шанс элитки 0.20")
	check(is_equal_approx(MonsterHardcoreData.ELITE_HP_MULT, 1.65) and is_equal_approx(MonsterHardcoreData.ELITE_DAMAGE_MULT, 1.35) and MonsterHardcoreData.ELITE_DEFENSE_ADD == 20, "data: элитка HP x1.65 / урон x1.35 / защита +20")

	# ---------- Элитка: детерминизм и доля ----------
	var e1 := MonsterHardcoreData.roll_is_elite("hound_forest", "spawn_shadow_hound:20:52", 1, false)
	var e2 := MonsterHardcoreData.roll_is_elite("hound_forest", "spawn_shadow_hound:20:52", 1, false)
	check(e1 == e2, "elite: детерминизм — один и тот же бросок по zone|spawn|day")
	check(not MonsterHardcoreData.roll_is_elite("abyss_rift", "spawn_abyss_reaver:68:36", 1, true), "elite: босс никогда не элитка")
	check(not MonsterHardcoreData.roll_is_elite("hound_forest", "", 1, false), "elite: пустой spawn_id — не элитка")
	var elite_count := 0
	for i in 1000:
		if MonsterHardcoreData.roll_is_elite("hound_forest", "spawn_shadow_hound:%d:%d" % [i, i * 7 % 71], 3, false):
			elite_count += 1
	print("ELITE rate over 1000 spawns: %d" % elite_count)
	check(elite_count >= 150 and elite_count <= 250, "elite: доля элиток ~20% (получено %d/1000)" % elite_count)

	# ---------- build_spawn_stats: босс, глубина, элитка ----------
	var base: Dictionary = MonsterStats.new().get_stats("abyss_reaver")
	var boss_stats := MonsterHardcoreData.build_spawn_stats("abyss_reaver", base, "abyss_rift", Vector2i(68, 36), "spawn_abyss_reaver:68:36", 1)
	check(bool(boss_stats.get("is_boss", false)) and int(boss_stats["hp"]) == 1200 and int(boss_stats["level"]) == 6, "spawn: жнец в арене (68,36) — босс 1200 HP ур. 6")
	var plain_stats := MonsterHardcoreData.build_spawn_stats("abyss_reaver", base, "abyss_rift", Vector2i(34, 17), _plain_spawn_id("abyss_rift", "abyss_reaver", 1), 1)
	check(not bool(plain_stats.get("is_boss", false)) and int(plain_stats["hp"]) == 460, "spawn: жнец вне арены (34,17) — обычный 460 HP")
	var miner_base: Dictionary = MonsterStats.new().get_stats("dread_miner")
	var deep5 := MonsterHardcoreData.build_spawn_stats("dread_miner", miner_base, "mine_depth_5", Vector2i(47, 41), _plain_spawn_id("mine_depth_5", "dread_miner", 1), 1)
	check(int(deep5["hp"]) == 442 and int(deep5["damage"]) == 57, "spawn: рудокоп на 5 ярусе +30% (442 HP / 57 dmg)")
	var deep3 := MonsterHardcoreData.build_spawn_stats("dread_miner", miner_base, "mine_depth_3", Vector2i(48, 40), _plain_spawn_id("mine_depth_3", "dread_miner", 1), 1)
	check(int(deep3["hp"]) == 374, "spawn: рудокоп на 3 ярусе +10% (374 HP)")
	var esid := _elite_spawn_id("hound_forest", "shadow_hound", 1)
	check(esid != "", "spawn: найден элитный спавн гончей на день 1 (%s)" % esid)
	var hound_base: Dictionary = MonsterStats.new().get_stats("shadow_hound")
	var elite_stats := MonsterHardcoreData.build_spawn_stats("shadow_hound", hound_base, "hound_forest", Vector2i(20, 52), esid, 1)
	check(bool(elite_stats.get("is_elite", false)) and int(elite_stats["hp"]) == 124 and int(elite_stats["damage"]) == 20 and int(elite_stats["defense"]) == 32 and int(elite_stats["exp"]) == 70, "spawn: элитка гончей 124 HP / 20 dmg / 32 def / 70 xp")
	check(String(elite_stats["name"]).begins_with("★ Элитный"), "spawn: у элитки префикс в имени")

	# ---------- Лут и золото (чистые функции) ----------
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var boss_loot_ok := true
	for i in 20:
		var drops: Dictionary = MonsterHardcoreData.roll_loot("abyss_reaver", false, true, rng)
		if int(drops.get("reaper_essence", 0)) < 1 or int(drops.get("crystal", 0)) < 4 or int(drops.get("gold_ore", 0)) < 3:
			boss_loot_ok = false
	check(boss_loot_ok, "loot: лут босса всегда: эссенция 1+, кристалл 4+, руда 3+")
	var elite_loot_ok := true
	for i in 20:
		var drops2: Dictionary = MonsterHardcoreData.roll_loot("shadow_hound", true, false, rng)
		if int(drops2.get("hound_fang", 0)) < 1:
			elite_loot_ok = false
	check(elite_loot_ok, "loot: элитная гончая всегда даёт трофей (клык)")
	var essence_ok := true
	for i in 50:
		var drops3: Dictionary = MonsterHardcoreData.roll_loot("abyss_reaver", false, false, rng)
		if int(drops3.get("reaper_essence", 0)) < 1:
			essence_ok = false
	check(essence_ok, "loot: обычный жнец всегда даёт эссенцию (гарантия TROPHY_LOOT сохранена)")
	var gold_ok := true
	for i in 100:
		var g := MonsterHardcoreData.roll_gold("shadow_hound", false, false, "hound_forest", rng)
		if g < 5 or g > 9:
			gold_ok = false
		var ge := MonsterHardcoreData.roll_gold("shadow_hound", true, false, "hound_forest", rng)
		if ge < 10 or ge > 18:
			gold_ok = false
		var gb := MonsterHardcoreData.roll_gold("abyss_reaver", false, true, "abyss_rift", rng)
		if gb < 180 or gb > 240:
			gold_ok = false
	check(gold_ok, "loot: золото гончая 5-9, элитка 10-18, босс 180-240")
	var miner_gold_ok := true
	for i in 50:
		var gm := MonsterHardcoreData.roll_gold("dread_miner", false, false, "mine_depth_5", rng)
		if gm < 39 or gm > 60:
			miner_gold_ok = false
	check(miner_gold_ok, "loot: золото рудокопа на 5 ярусе 39-60 (+30%)")

	# ---------- MonsterAI: замах, исполнение, стан прерывает ----------
	var species := ["shadow_hound", "ash_crawler", "gloam_stalker", "crystal_golem", "dread_miner", "abyss_reaver"]
	var dists := {"shadow_hound": 100.0, "ash_crawler": 80.0, "gloam_stalker": 80.0, "crystal_golem": 50.0, "dread_miner": 100.0, "abyss_reaver": 50.0}
	check(MonsterAI.State.WINDUP == 8, "ai: State.WINDUP == 8")
	for mid in species:
		var ai := MonsterAI.new()
		ai.setup(mid, Vector2.ZERO)
		ai.set_special(MonsterHardcoreData.get_special_attack(mid), MonsterHardcoreData.get_ai_overrides(mid, false))
		var self_pos := Vector2.ZERO
		var target_pos := Vector2(float(dists[mid]), 0.0)
		var started: bool = ai._try_start_special_windup(self_pos, target_pos, true)
		check(started and ai.get_state() == MonsterAI.State.WINDUP, "ai: %s начинает замах спец-атаки" % mid)
		var elapsed := 0.0
		var executed := false
		var windup_seen := false
		var guard := 0
		while guard < 40 and not executed:
			guard += 1
			var dec: Dictionary = ai.update(0.1, self_pos, 1.0, target_pos, true)
			elapsed += 0.1
			if bool(dec.get("windup_active", false)):
				windup_seen = true
				check(float(dec.get("windup_progress", -1.0)) >= 0.0 and float(dec.get("windup_progress", 2.0)) <= 1.0, "ai: %s прогресс замаха 0..1" % mid)
			if not (dec.get("execute_special", {}) as Dictionary).is_empty():
				executed = true
				check(String((dec["execute_special"] as Dictionary).get("id", "")) == String(MonsterHardcoreData.get_special_attack(mid).get("id", "")), "ai: %s исполняет свою спец-атаку" % mid)
		check(windup_seen, "ai: %s телеграф активен во время замаха" % mid)
		check(executed and elapsed >= float(MonsterHardcoreData.get_ai_overrides(mid, false).get("special_windup", 0.5)), "ai: %s замах %.2f с (>= 0.5) до исполнения" % [mid, elapsed])
	# Стан прерывает замах: прерванная спец-атака не исполняется, пока идёт стан.
	# (После выхода из стана монстр вправе начать НОВЫЙ замах — проверяется
	# только окно стана 0.9 с, а не 2 с: за 2 с новый замах успел бы исполниться.)
	var ai2 := MonsterAI.new()
	ai2.setup("shadow_hound", Vector2.ZERO)
	ai2.set_special(MonsterHardcoreData.get_special_attack("shadow_hound"), MonsterHardcoreData.get_ai_overrides("shadow_hound", false))
	check(ai2._try_start_special_windup(Vector2.ZERO, Vector2(100, 0), true), "ai: гончая в замахе перед станом")
	ai2.apply_stun(1.0)
	check(ai2.get_state() == MonsterAI.State.STUNNED, "ai: стан прерывает замах (STUNNED)")
	var executed_after_stun := false
	var stunned_throughout := true
	for i in 9:
		var dec2: Dictionary = ai2.update(0.1, Vector2.ZERO, 1.0, Vector2(100, 0), true)
		if ai2.get_state() != MonsterAI.State.STUNNED:
			stunned_throughout = false
		if not (dec2.get("execute_special", {}) as Dictionary).is_empty():
			executed_after_stun = true
	check(stunned_throughout, "ai: стан держит монстра 0.9 с без выхода из STUNNED")
	check(not executed_after_stun, "ai: прерванный станом замах не исполняется в окно стана")

	# ---------- BossAbyssController: фазы, тройной рывок, передышка ----------
	var ctrl := BossAbyssController.new()
	var out1: Dictionary = ctrl.update(0.1, 1.0, Vector2.ZERO, Vector2(100, 0), true, false)
	check(ctrl.get_phase() == 1 and not bool(out1.get("phase_changed", false)), "boss: фаза 1 на полном HP")
	var out2: Dictionary = ctrl.update(0.1, 0.60, Vector2.ZERO, Vector2(100, 0), true, false)
	check(bool(out2.get("phase_changed", false)) and ctrl.get_phase() == 2, "boss: переход в фазу 2 на 60% HP")
	check(bool(out2.get("windup_active", false)) and String((out2.get("windup_skill", {}) as Dictionary).get("id", "")) == "boss_ring", "boss: на переходе в Ф2 — замах кольца")
	var ring_executed := false
	for i in 20:
		var d: Dictionary = ctrl.update(0.1, 0.60, Vector2.ZERO, Vector2(100, 0), true, false)
		if not (d.get("execute_skill", {}) as Dictionary).is_empty():
			ring_executed = true
			check(String((d["execute_skill"] as Dictionary).get("id", "")) == "boss_ring", "boss: кольцо исполняется после замаха 0.8 с")
			break
	check(ring_executed, "boss: кольцо Ф2 исполнено")
	var out3: Dictionary = ctrl.update(0.1, 0.25, Vector2.ZERO, Vector2(100, 0), true, false)
	check(bool(out3.get("phase_changed", false)) and ctrl.get_phase() == 3, "boss: переход в фазу 3 на 25% HP")
	check(String((out3.get("windup_skill", {}) as Dictionary).get("id", "")) == "boss_cataclysm", "boss: на переходе в Ф3 — замах катаклизма")
	for i in 20:
		var d3: Dictionary = ctrl.update(0.1, 0.25, Vector2.ZERO, Vector2(100, 0), true, false)
		if not (d3.get("execute_skill", {}) as Dictionary).is_empty():
			break
	ctrl.set("_skill_cd", 0.0)
	var rush_executes := 0
	var rush_windup := 0.0
	var guard2 := 0
	while guard2 < 60 and rush_executes < 3:
		guard2 += 1
		var d4: Dictionary = ctrl.update(0.1, 0.25, Vector2.ZERO, Vector2(100, 0), true, false)
		if bool(d4.get("windup_active", false)):
			rush_windup += 0.1
		if not (d4.get("execute_skill", {}) as Dictionary).is_empty():
			if String((d4["execute_skill"] as Dictionary).get("id", "")) == "boss_triple_rush":
				rush_executes += 1
	check(rush_executes == 3, "boss: тройной рывок — ровно 3 исполнения (получено %d)" % rush_executes)
	check(ctrl.is_exhausted() and is_equal_approx(ctrl.get_speed_multiplier(), 0.0), "boss: после тройного рывка — передышка, скорость 0")
	var exhaust_left := 0.0
	for i in 20:
		var d5: Dictionary = ctrl.update(0.1, 0.25, Vector2.ZERO, Vector2(100, 0), true, false)
		exhaust_left += 0.1
		if not bool(d5.get("exhausted", false)):
			break
	check(exhaust_left >= 1.3 and exhaust_left <= 1.6, "boss: передышка длится 1.4 с (получено %.1f)" % exhaust_left)
	check(is_equal_approx(ctrl.get_speed_multiplier(), 1.25), "boss: в фазе 3 скорость x1.25 после передышки")

	# ---------- Живая сцена ----------
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	add_child(main)
	await _wait(5)
	main.start_new_game()
	await _wait(3)
	var player = main.player
	main.set_player_hp(main.player_max_hp)

	# --- Элитка в живой зоне: поля, аура, x2 золото, трофей, x2 опыт ---
	main.load_zone("hound_forest", Vector2i(20, 50))
	await _wait(10)
	player = main.player
	main.set_player_hp(main.player_max_hp)
	var elite = main._spawn_monster(Vector2i(5, 20), "shadow_hound", esid)
	await _wait(3)
	check(elite != null and bool(elite.get("is_elite")), "live: элитная гончая заспавнена по детерминированному id")
	if elite != null:
		check(int(elite.get("max_hp")) == 124 and int(elite.get("damage")) == 20 and int(elite.get("defense")) == 32, "live: элитка 124 HP / 20 dmg / 32 def")
		check(int(elite.get("xp_reward")) == 70, "live: элитка даёт x2 опыта (70)")
		var aura: Node = elite.get_node_or_null("Visual/EliteAura")
		check(aura != null and (aura as Node2D).visible, "live: у элитки золотая аура")
		var xp_before: int = Progress.get_xp() # полный опыт (main.player_xp — внутриуровневый)
		var gold_before: int = main.gold
		var fang_before: int = Inventory.get_count("hound_fang")
		player.global_position = (elite as Node2D).global_position + Vector2(-60, 0)
		await _wait(2)
		elite.take_damage(99999, player.global_position)
		await _wait(5)
		var gold_delta: int = int(main.gold) - gold_before
		check(gold_delta >= 10 and gold_delta <= 18, "live: элитка даёт x2 золота (получено %d)" % gold_delta)
		check(Inventory.get_count("hound_fang") > fang_before, "live: элитка даёт гарантированный трофей (клык)")
		check(int(Progress.get_xp()) - xp_before == 70, "live: элитка даёт 70 опыта (35 база + 35 надбавка)")

	# --- Телеграф и стан в живой сцене ---
	main.load_zone("hound_forest", Vector2i(20, 50))
	await _wait(10)
	player = main.player
	main.set_player_hp(main.player_max_hp)
	var hound := _find_plain("shadow_hound")
	check(hound != null, "live: гончая найдена в hound_forest")
	if hound != null:
		# Позиция с прямой видимостью: замах живёт, только пока монстр видит героя.
		var hpos: Vector2 = (hound as Node2D).global_position
		var los_ok := false
		for off in [Vector2(100, 0), Vector2(-100, 0), Vector2(0, 100), Vector2(0, -100), Vector2(70, 70), Vector2(-70, -70), Vector2(100, 60), Vector2(-100, -60)]:
			player.global_position = hpos + off
			await _wait(2)
			if hound._sees_player(player):
				los_ok = true
				break
		check(los_ok, "live: найдена позиция с прямой видимостью гончей")
		var hai = hound.get("_ai")
		var hskill: Dictionary = MonsterHardcoreData.get_special_attack("shadow_hound")
		var started_live: bool = hai._try_start_special_windup((hound as Node2D).global_position, player.global_position, true)
		check(started_live and hound.get_ai_state() == MonsterAI.State.WINDUP, "live: гончая входит в замах (WINDUP)")
		hound._draw_skill_telegraph(hskill, Vector2.RIGHT, player.global_position)
		await _wait(2)
		check((hound.get("_visual") as Node).is_telegraph_visible(), "live: телеграф рывка виден во время замаха")
		hound.apply_stun(1.0)
		await _wait(2)
		check(hound.get_ai_state() == MonsterAI.State.STUNNED, "live: стан прерывает замах (STUNNED)")
		check(not (hound.get("_visual") as Node).is_telegraph_visible(), "live: стан гасит телеграф")

	# --- Панцирь ползуна ---
	main.load_zone("ash_wastes", Vector2i(48, 59))
	await _wait(10)
	player = main.player
	main.set_player_hp(main.player_max_hp)
	var crawler := _find_plain("ash_crawler")
	check(crawler != null, "live: ползун найден в ash_wastes")
	if crawler != null:
		player.global_position = (crawler as Node2D).global_position + Vector2(40, 0)
		await _wait(2)
		check(not crawler.is_shell_active() and crawler.get_defense() == 28, "live: ползун без панциря — защита 28")
		crawler.apply_combat_hit(70, CombatStatusData.DamageType.PHYSICAL, player.global_position)
		check(crawler.is_shell_active(), "live: ползун ниже 45% HP втягивается в панцирь")
		check(crawler.get_defense() == 73, "live: панцирь +45 защиты (28 -> 73)")
		await _wait_sec(0.3)
		var dealt_shell: int = crawler.apply_combat_hit(30, CombatStatusData.DamageType.PHYSICAL, player.global_position)
		check(dealt_shell == 17, "live: удар 30 по панцирю -> 17 (защита 73)")
		# Игрок отходит: ползун засыпает вдали (таймер панциря тикает всё равно).
		main.set_player_hp(main.player_max_hp)
		player.global_position = main.cell_center(Vector2i(5, 5))
		await _wait_sec(4.0)
		check(not crawler.is_shell_active() and crawler.get_defense() == 28, "live: панцирь спал через 3.5 с, защита снова 28")

	# --- Босс в живой сцене: фазы, телеграф, лут ---
	main.load_zone("abyss_rift", Vector2i(60, 36))
	await _wait(10)
	player = main.player
	main.set_player_hp(main.player_max_hp)
	var boss_m: Node = main._spawn_monster(Vector2i(68, 36), "abyss_reaver")
	await _wait(3)
	check(boss_m != null and bool(boss_m.get("is_boss")), "live: босс заспавнен в арене (68,36)")
	if boss_m != null:
		check(int(boss_m.get("max_hp")) == 1200 and int(boss_m.get("damage")) == 64 and int(boss_m.get("xp_reward")) == 950, "live: босс 1200 HP / 64 dmg / 950 xp")
		player.global_position = (boss_m as Node2D).global_position + Vector2(90, 0)
		await _wait(3)
		main.set_player_hp(main.player_max_hp)
		boss_m.set("hp", 780)
		await _wait(3)
		check(boss_m.get_boss_phase() == 2 and bool(_phase_seen.get(2, false)), "live: босс перешёл в фазу 2 на 65% HP (сигнал boss_phase_changed)")
		check((boss_m.get("_visual") as Node).is_telegraph_visible(), "live: на переходе в Ф2 виден телеграф кольца")
		main.set_player_hp(main.player_max_hp)
		player.global_position = (boss_m as Node2D).global_position + Vector2(500, 0)
		await _wait(2)
		player.global_position = (boss_m as Node2D).global_position + Vector2(90, 0)
		await _wait(3)
		main.set_player_hp(main.player_max_hp)
		boss_m.set("hp", 360)
		await _wait(3)
		check(boss_m.get_boss_phase() == 3 and bool(_phase_seen.get(3, false)), "live: босс перешёл в фазу 3 на 30% HP (сигнал boss_phase_changed)")
		check((boss_m.get("_visual") as Node).is_telegraph_visible(), "live: на переходе в Ф3 виден телеграф катаклизма")
		var ess_before: int = Inventory.get_count("reaper_essence")
		var cry_before: int = Inventory.get_count("crystal")
		var gore_before: int = Inventory.get_count("gold_ore")
		var gold_before_boss: int = main.gold
		var xp_before_boss: int = Progress.get_xp() # полный опыт, не внутриуровневый main.player_xp
		boss_m.take_damage(99999, player.global_position)
		await _wait(5)
		check(Inventory.get_count("reaper_essence") - ess_before >= 1, "live: лут босса — эссенция 1+")
		check(Inventory.get_count("crystal") - cry_before >= 4, "live: лут босса — кристалл 4+")
		check(Inventory.get_count("gold_ore") - gore_before >= 3, "live: лут босса — золотая руда 3+")
		var boss_gold: int = int(main.gold) - gold_before_boss
		check(boss_gold >= 180 and boss_gold <= 240, "live: золото босса 180-240 (получено %d)" % boss_gold)
		check(int(Progress.get_xp()) - xp_before_boss == 950, "live: босс даёт 950 опыта")

	# --- Геометрия спец-атак (та же, что у телеграфа) ---
	var geo_hound := _find_plain("shadow_hound")
	if geo_hound == null:
		main.load_zone("hound_forest", Vector2i(20, 50))
		await _wait(10)
		player = main.player
		geo_hound = _find_plain("shadow_hound")
	if geo_hound != null:
		var pos: Vector2 = (geo_hound as Node2D).global_position
		var line_skill: Dictionary = {"shape": &"line", "range_px": 145.0, "radius_px": 30.0}
		check(geo_hound._special_hits_player(line_skill, Vector2.RIGHT, pos + Vector2(100, 0), pos + Vector2(100, 0)), "geo: линия бьёт цель на оси")
		check(not geo_hound._special_hits_player(line_skill, Vector2.RIGHT, pos + Vector2(100, 0), pos + Vector2(100, 60)), "geo: линия не бьёт цель сбоку (60 px)")
		check(not geo_hound._special_hits_player(line_skill, Vector2.RIGHT, pos + Vector2(100, 0), pos + Vector2(300, 0)), "geo: линия не бьёт цель за дальностью")
		var cone_skill: Dictionary = {"shape": &"cone", "range_px": 125.0, "radius_px": 56.0, "cone_deg": 65.0}
		check(geo_hound._special_hits_player(cone_skill, Vector2.RIGHT, pos + Vector2(100, 0), pos + Vector2(100, 0)), "geo: конус бьёт цель на оси")
		check(not geo_hound._special_hits_player(cone_skill, Vector2.RIGHT, pos + Vector2(100, 0), pos + Vector2(100, -90)), "geo: конус не бьёт цель вне угла")
		var circle_skill: Dictionary = {"shape": &"circle", "radius_px": 88.0}
		check(geo_hound._special_hits_player(circle_skill, Vector2.RIGHT, pos, pos + Vector2(50, 0)), "geo: круг бьёт цель внутри радиуса")
		check(not geo_hound._special_hits_player(circle_skill, Vector2.RIGHT, pos, pos + Vector2(120, 0)), "geo: круг не бьёт цель вне радиуса")
		var target_skill: Dictionary = {"shape": &"target_circle", "radius_px": 68.0}
		check(geo_hound._special_hits_player(target_skill, Vector2.RIGHT, pos + Vector2(100, 0), pos + Vector2(100, 0)), "geo: круг в точку бьёт цель в точке")
		check(not geo_hound._special_hits_player(target_skill, Vector2.RIGHT, pos + Vector2(100, 0), pos + Vector2(200, 0)), "geo: круг в точку не бьёт цель вдали")

	# --- Сейв v6 после Этапа 2: пишется и грузится ---
	check(main.save_game(), "save: сейв v6 пишется после Этапа 2")
