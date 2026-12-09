extends Node
## Этап 1 — Система урона (CombatStatusData / CombatDamage): формула урона,
## крит x1.5, сопротивления, выносливость (спринт/удар/реген), i-frames
## 0.45/0.14, knockback, DoT-тики 0.5 с, стан, цифры урона, сон сбрасывает
## состояния, смерть от DoT → классический GAME OVER, старый сейв v6.
## Запуск: timeout 300 godot --headless --path . res://tests/combat_probe.tscn

var _passes := 0
var _failures: Array[String] = []

var _hero_damaged := false
var _monster_damaged := false
var _status_seen := false
var _stamina_seen := false
var _hero_died := false


func check(cond: bool, test_name: String) -> void:
	if cond:
		_passes += 1
		print("PASS: ", test_name)
	else:
		_failures.append(test_name)
		print("FAIL: ", test_name)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Events.hero_damaged.connect(func(_a: int, _b: int, _c: bool) -> void: _hero_damaged = true)
	Events.monster_damaged.connect(func(_id: String, _a: int, _b: int, _c: bool) -> void: _monster_damaged = true)
	Events.status_applied.connect(func(_t: String, _s: int, _d: float) -> void: _status_seen = true)
	Events.stamina_changed.connect(func(_c: float, _m: float) -> void: _stamina_seen = true)
	Events.hero_died.connect(func(_k: String) -> void: _hero_died = true)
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


func _has_damage_number(m: Node, text: String) -> bool:
	for c in m.get_children():
		if c is Label and String((c as Label).text) == text:
			return true
	return false


func _run() -> void:
	TimeSystem.frozen = true

	# ---------- Чистая математика (без сцены) ----------
	var phys := CombatStatusData.DamageType.PHYSICAL
	var fire := CombatStatusData.DamageType.FIRE
	var dark := CombatStatusData.DamageType.DARK
	check(CombatStatusData.DamageType.size() == 4, "types: ровно 4 типа урона (физ/огонь/яд/тьма)")
	check(CombatStatusData.damage_type_of("obsidian_blade") == dark, "types: obsidian_blade — тьма")
	check(CombatStatusData.damage_type_of("iron_sword") == phys, "types: iron_sword — физический")
	check(CombatStatusData.damage_type_of("spark_bolt") == fire, "types: spark_bolt — огонь")
	check(CombatStatusData.damage_type_of("no_such_weapon") == phys, "types: неизвестное оружие — физический")
	check(CombatStatusData.status_for_damage(fire) == CombatStatusData.StatusEffect.BURN, "types: огонь -> ожог")
	check(CombatStatusData.status_for_damage(dark) == CombatStatusData.StatusEffect.NONE, "types: тьма -> без статуса")
	# Профили: только 6 живых видов, без defense, без фантомов.
	var profiles: Dictionary = CombatStatusData.MONSTER_PROFILES
	check(profiles.size() == 6, "profiles: ровно 6 видов монстров")
	check(not profiles.has("wisp") and not profiles.has("bone_warrior"), "profiles: нет фантомов wisp/bone_warrior")
	check(profiles.has("gloam_stalker") and profiles.has("abyss_reaver"), "profiles: есть gloam_stalker и abyss_reaver")
	var no_def := true
	for mid in profiles.keys():
		var p: Dictionary = profiles[mid]
		if p.has("defense"):
			no_def = false
		if not (p.has("resistances") and p.has("on_hit_status") and p.has("on_hit_chance") and p.has("attack_damage_type")):
			no_def = false
	check(no_def, "profiles: у профилей нет defense, есть resistances/on_hit/attack_type")
	# Формула: атака x 100 / (100 + защита), пол 25%, минимум 1.
	check(BalanceSystem.damage_taken(100, 0) == 100, "formula: damage_taken(100, 0) == 100")
	check(BalanceSystem.damage_taken(100, 100) == 50, "formula: damage_taken(100, 100) == 50")
	check(BalanceSystem.damage_taken(100, 300) == 25, "formula: damage_taken(100, 300) == 25 (пол 25%)")
	check(BalanceSystem.damage_taken(100, 900) == 25, "formula: damage_taken(100, 900) == 25 (пол держится)")
	check(BalanceSystem.damage_taken(40, 1000) == 10, "formula: damage_taken(40, 1000) == 10 (пол 25% от 40)")
	check(BalanceSystem.damage_taken(0, 50) == 0, "formula: damage_taken(0, x) == 0")
	check(BalanceSystem.damage_taken(100, -5) == 100, "formula: отрицательная защита игнорируется")
	# Крит: одно значение на всю игру — x1.5.
	check(is_equal_approx(BalanceSystem.CRIT_MULTIPLIER, 1.5), "crit: BalanceSystem.CRIT_MULTIPLIER == 1.5")
	var crit_hit := CombatDamage.calc_damage(100.0, 0.0, BalanceSystem.CRIT_MULTIPLIER, true)
	check(crit_hit.damage == 150 and crit_hit.is_crit, "crit: calc_damage(100, 0, force_crit) == 150 x1.5")
	var plain_hit := CombatDamage.calc_damage(100.0, 100.0, BalanceSystem.CRIT_MULTIPLIER, true)
	check(plain_hit.damage == 75, "crit: calc_damage(100, 100, force_crit) == 75")
	var floored := CombatDamage.calc_damage(100.0, 900.0, BalanceSystem.CRIT_MULTIPLIER, false)
	check(floored.damage == 25, "formula: calc_damage(100, 900) == 25 (пол 25%)")
	# Сопротивления.
	check(CombatDamage.apply_resistance(100, fire, {fire: 0.5}) == 50, "resist: огонь 50% -> 100 -> 50")
	check(CombatDamage.apply_resistance(100, phys, CombatStatusData.monster_resistances("crystal_golem")) == 80, "resist: голем физ 20% -> 100 -> 80")
	check(CombatDamage.apply_resistance(100, dark, CombatStatusData.monster_resistances("crystal_golem")) == 100, "resist: голем без сопротивления тьме -> 100")
	# Выносливость: спринт/удар/реген.
	var cd := CombatDamage.new(100, 0, 100.0)
	check(cd.try_spend_stamina(14.0) and is_equal_approx(cd.get_stamina(), 86.0), "stamina: удар -14 -> 86")
	check(not cd.try_spend_stamina(100.0) and is_equal_approx(cd.get_stamina(), 86.0), "stamina: удар без запаса отклонён")
	cd.spend_sprint_stamina(1.0)
	check(is_equal_approx(cd.get_stamina(), 64.0), "stamina: спринт 1 с -22 -> 64")
	cd.regen_stamina(0.5, false)
	check(is_equal_approx(cd.get_stamina(), 64.0), "stamina: реген раньше 0.8 с не идёт")
	cd.regen_stamina(0.5, false)
	check(is_equal_approx(cd.get_stamina(), 74.0), "stamina: реген после задержки +10 за 0.5 с")
	cd.regen_stamina(1.0, true)
	check(is_equal_approx(cd.get_stamina(), 74.0), "stamina: в спринте регена нет")
	# i-frames.
	var cd2 := CombatDamage.new(100, 0, 100.0)
	cd2.grant_invuln(0.45)
	var blocked := cd2.take_hit(50.0, phys, {}, Vector2.RIGHT)
	check(blocked.blocked_by_invuln and cd2.get_hp() == 100, "iframes: удар в окне 0.45 с заблокирован")
	cd2.tick_invuln(0.45)
	var landed := cd2.take_hit(50.0, phys, {}, Vector2.RIGHT)
	check(not landed.blocked_by_invuln and cd2.get_hp() == 50, "iframes: после окна удар проходит (100 -> 50)")
	# Knockback: смещение и затухание.
	var cd3 := CombatDamage.new(100, 0, 100.0)
	cd3.apply_knockback(Vector2.RIGHT, 260.0)
	var off := cd3.update_knockback(0.1)
	check(off.x > 20.0 and off.x < 30.0, "knockback: смещение за 0.1 с ~26 px")
	for i in 120:
		cd3.update_knockback(0.016)
	check(cd3.update_knockback(0.016) == Vector2.ZERO, "knockback: затухает до нуля")
	# DoT-тики 0.5 с и стан.
	var cd4 := CombatDamage.new(100, 0, 100.0)
	check(cd4.apply_status(CombatStatusData.StatusEffect.BURN), "status: ожог накладывается")
	check(cd4.tick_statuses(0.25) == 0, "status: тик раньше 0.5 с не срабатывает")
	check(cd4.tick_statuses(0.25) == 3, "status: тик ожога 5 dps x 0.5 с = 3")
	check(cd4.get_hp() == 97, "status: HP после тика 97")
	var total := 0
	for i in 5:
		total += cd4.tick_statuses(0.5)
	check(total == 15 and cd4.get_hp() == 82, "status: 5 тиков ожога = 15, HP 82")
	check(not cd4.has_status(CombatStatusData.StatusEffect.BURN), "status: ожог истёк за 3 с")
	var cd5 := CombatDamage.new(100, 0, 100.0)
	cd5.apply_status(CombatStatusData.StatusEffect.STUN, 1.2)
	check(cd5.is_stunned(), "status: стан активен")
	for i in 3:
		cd5.tick_statuses(0.5)
	check(not cd5.is_stunned(), "status: стан истёк за 1.2 с")

	# ---------- Живая сцена ----------
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	add_child(main)
	await _wait(5)
	main.start_new_game()
	await _wait(3)
	var player = main.player
	check(main.get_player_stamina_max() == 100.0, "live: stamina max на 1 уровне = 100")
	check(main.get_player_damage_type() == phys, "live: тип урона героя без тёмного клинка — физический")

	# --- Гончая: удар, сопротивление тьме, i-frames, DoT-смерть ---
	main.load_zone("hound_forest", Vector2i(20, 50))
	await _wait(10)
	player = main.player # load_zone перерождает игрока (_spawn_player)
	var hound := _find_monster("shadow_hound")
	check(hound != null, "live: гончая найдена в hound_forest")
	if hound == null:
		return
	player.global_position = (hound as Node2D).global_position + Vector2(40, 0)
	await _wait(2)
	_monster_damaged = false
	var dealt: int = hound.apply_combat_hit(30, phys, player.global_position)
	# Этап 2: гончая 75 HP, защита 12: damage_taken(30, 12) = 27 (75 -> 48).
	check(dealt == 27 and int(hound.get("hp")) == 48, "live: удар 30 по гончей с защитой 12 -> 27 (75 -> 48)")
	check(_monster_damaged, "live: сигнал monster_damaged")
	check(_has_damage_number(hound, "-27"), "live: цифра урона -27 над гончей")
	check(hound.apply_combat_hit(30, phys, player.global_position) == 0, "live: повторный удар в i-frames 0.14 с = 0")
	await _wait_sec(0.3)
	var dealt_dark: int = hound.apply_combat_hit(10, dark, player.global_position)
	# damage_taken(10, 12) = 9, сопротивление тьме 25% -> 7 (48 -> 41).
	check(dealt_dark == 7 and int(hound.get("hp")) == 41, "live: тьма по гончей с сопр. 25%: 10 -> 7 (48 -> 41)")
	await _wait_sec(0.3)
	hound.apply_status_effect(CombatStatusData.StatusEffect.BURN, 6.0, 100.0, "probe")
	check(hound.has_status(CombatStatusData.StatusEffect.BURN), "live: ожог на гончей")
	check("Огонь" in hound.get_active_status_labels(), "live: метка статуса 'Огонь' у гончей")
	await _wait_sec(1.0)
	check(bool(hound.get("is_dead")), "live: гончая умерла от DoT-тика")

	# --- Голем: сопротивления, Дуга жара (ожог + стан), Искра ---
	main.load_zone("mine", Vector2i(47, 36))
	await _wait(10)
	player = main.player # load_zone перерождает игрока (_spawn_player)
	var golem := _find_monster("crystal_golem")
	check(golem != null, "live: голем найден в шахте")
	if golem == null:
		return
	player.global_position = (golem as Node2D).global_position + Vector2(60, 0)
	await _wait(2)
	# Этап 2: голем 260 HP, защита 55: damage_taken(50, 55) = 32,
	# сопротивление физ/огню 20% -> 26.
	check(golem.apply_combat_hit(50, phys, player.global_position) == 26, "live: физ 50 по голему с защитой 55 и сопр. 20% -> 26")
	await _wait_sec(0.3)
	check(golem.apply_combat_hit(50, fire, player.global_position) == 26, "live: огонь 50 по голему с защитой 55 и сопр. 20% -> 26")
	await _wait_sec(0.3)
	player.global_position = (golem as Node2D).global_position + Vector2(-60, 0)
	await _wait(2)
	main._on_spell_effect("flame_arc", {"damage": 24, "radius_tiles": 3.0, "stun_sec": 1.2, "aim_dir": Vector2.RIGHT})
	check(golem.has_status(CombatStatusData.StatusEffect.BURN), "live: Дуга жара наложила ожог")
	check(golem.is_stunned() and golem.get_ai_state() == MonsterAI.State.STUNNED, "live: Дуга жара — реальный стан MonsterAI")
	await _wait_sec(0.3)
	var golem_hp_before := int(golem.get("hp"))
	main._on_spell_effect("spark_bolt", {"damage": 14, "range_tiles": 6.0})
	# Этап 2: damage_taken(14, 55) = 9, сопротивление огню 20% -> 7.
	check(int(golem.get("hp")) == golem_hp_before - 7, "live: Искра 14 по голему с защитой 55 и сопр. 20% -> 7")
	await _wait_sec(2.0)
	check(not golem.is_stunned(), "live: стан голема истёк")

	# --- Герой в деревне: knockback, i-frames, статусы, сон ---
	main.load_zone("village", Vector2i(26, 50))
	await _wait(5)
	player = main.player # load_zone перерождает игрока (_spawn_player)
	main.set_player_hp(main.player_max_hp)
	await _wait(2)
	# Выносливость v2: атаки не блокируются; при >= 10 удар усиленный x1.15
	# за 10 ед.; реген 36/с стоя (задержка 0.35 с).
	player.set_stamina(50.0)
	main.hud.refresh()
	check(is_equal_approx(player.get_stamina(), 50.0), "live: set_stamina(50)")
	var stamina_bar = main.hud.get("_stamina_bar")
	check(stamina_bar != null and is_equal_approx(float(stamina_bar.value), 50.0), "live: HUD показывает выносливость 50")
	player.set_stamina(10.0)
	# В деревне нет цели: удар не попал (false), но замах при 10 потратил
	# 10 на усиление — атаки больше не отклоняются.
	check(not player.try_attack(), "live v2: в деревне нет цели — удар не попал")
	check(is_equal_approx(player.get_stamina(), 0.0), "live v2: замах при 10 потратил 10 на усиление (10 -> 0)")
	# Кулдаун 0.45 с тикает в _physics_process, а таймер — по idle-часам:
	# в тяжёлой зоне (декор деревни) физика отстаёт, запаса 0.05 с мало.
	await get_tree().create_timer(0.8).timeout # кулдаун удара 0.45 с
	player.set_stamina(50.0)
	player.try_attack()
	check(is_equal_approx(player.get_stamina(), 40.0), "live v2: замах потратил 10 выносливости (50 -> 40)")
	check(_stamina_seen, "live: сигнал stamina_changed")
	# Реген v2: 36/с стоя — за 2 с почти до капа 100.
	player.set_stamina(50.0)
	await _wait_sec(2.0)
	check(player.get_stamina() > 60.0, "live v2: реген выносливости 36/с стоя (50 -> %.0f за 2 с)" % player.get_stamina())
	# Knockback: удар слева толкает вправо.
	var pos0: Vector2 = player.global_position
	player.take_damage(10, pos0 + Vector2(-32, 0), phys)
	await _wait(10)
	check(player.global_position.x > pos0.x + 2.0, "live: knockback отбросил героя вправо")
	check(_hero_damaged, "live: сигнал hero_damaged")
	await _wait_sec(0.6)
	# i-frames героя 0.45 с.
	main.set_player_hp(main.player_max_hp)
	await _wait(2)
	player.take_damage(20, player.global_position + Vector2(-32, 0), phys)
	var hp_after_hit := int(player.get("hp"))
	check(hp_after_hit == 80, "live: удар 20 по герою без брони (100 -> 80)")
	player.take_damage(20, player.global_position + Vector2(-32, 0), phys)
	check(int(player.get("hp")) == 80, "live: повторный удар в i-frames 0.45 с заблокирован")
	await _wait_sec(0.6)
	player.take_damage(20, player.global_position + Vector2(-32, 0), phys)
	check(int(player.get("hp")) == 60, "live: после окна i-frames удар проходит (80 -> 60)")
	# Статус на герое + строка статусов в HUD.
	_status_seen = false
	player.apply_status(CombatStatusData.StatusEffect.POISON, 6.0, 3.0, "probe")
	check(player.has_status(CombatStatusData.StatusEffect.POISON), "live: яд на герое")
	check(_status_seen, "live: сигнал status_applied")
	main.hud.refresh()
	var status_label = main.hud.get("_status_label")
	check(status_label != null and bool(status_label.visible) and String(status_label.text).contains("Яд"), "live: HUD показывает статус 'Яд'")
	var hp_before_dot := int(player.get("hp"))
	await _wait_sec(1.2)
	check(int(player.get("hp")) < hp_before_dot, "live: DoT-тик яда снял HP герою")
	# Сон сбрасывает состояния.
	player.apply_status(CombatStatusData.StatusEffect.BURN, 6.0, 5.0, "probe")
	player.set_stamina(30.0)
	main._rest_at_bed()
	# Сон — кат-сцена 3.4 с, сброс состояний — в midpoint (1.7 с);
	# physics_frame идёт и на паузе, поэтому ждать надо таймером.
	await _wait_sec(2.2)
	check(not player.has_status(CombatStatusData.StatusEffect.BURN) and not player.has_status(CombatStatusData.StatusEffect.POISON), "live: сон сбросил статусы героя")
	check(is_equal_approx(player.get_stamina(), player.get_stamina_max()), "live: сон восстановил выносливость")
	check(not player.is_stunned(), "live: после сна нет стана")

	# --- Сейв v6: круг записи/чтения ---
	main.gold = 777
	check(main.save_game(), "save: контрольный сейв записан")
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("user://guild_rpg_save.json"))
	check(parsed is Dictionary and int(parsed.get("version", -1)) == 6, "save: версия файла 6")
	check(parsed is Dictionary and int(parsed.get("gold", -1)) == 777, "save: золото 777 в файле")
	main.gold = 0
	check(main.load_game() and main.gold == 777, "save: сейв v6 грузится, золото 777 восстановлено")
	player = main.player # load_game перерождает игрока через load_zone

	# --- Смерть от DoT → классический GAME OVER (последний тест) ---
	main.set_player_hp(main.player_max_hp)
	await _wait(2)
	_hero_died = false
	player.apply_status(CombatStatusData.StatusEffect.BURN, 10.0, 500.0, "probe")
	await _wait_sec(1.5)
	check(bool(player.get("is_dead")), "live: герой мёртв от DoT")
	check(_hero_died, "live: смерть от DoT — сигнал hero_died")
	check(main.get("_game_over_layer") != null, "live: смерть от DoT — экран GAME OVER показан")
	check(FileAccess.file_exists("user://guild_rpg_save.json"), "live: сейв цел после смерти от DoT")
	check(not FileAccess.file_exists("user://permadeath.lock"), "live: lock пермасмерти не создаётся")
