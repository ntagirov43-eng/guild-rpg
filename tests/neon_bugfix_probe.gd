extends Node
## Проба правок Neon (заход 2026-12-08): баги 1, 4, 5.
## Баг 1: stride монстров в VISUALS + MOTION_MODE_FLOATING в _ready().
## Баг 4: _on_dig_stone_broken — объединённый пул руд surface + deep на mine_depth_4/5.
## Баг 5: tick_statuses — остаток аккумулятора DoT не обнуляется.
## Баги 2 и 3 (карточки крафта, мастера) в этой пробе НЕ проверяются:
## они ждут дословных диффов Неона и внедряются отдельным заходом.
## Запуск: godot --headless --path . res://tests/neon_bugfix_probe.tscn

const MonsterScript := preload("res://scripts/monster.gd")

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

	# ---------- Баг 1: stride + motion_mode ----------
	var vis: Dictionary = MonsterScript.VISUALS
	check(float(vis["shadow_hound"]["stride"]) == 40.0, "bug1: stride shadow_hound 40")
	check(float(vis["ash_crawler"]["stride"]) == 30.0, "bug1: stride ash_crawler 30")
	check(float(vis["gloam_stalker"]["stride"]) == 42.0, "bug1: stride gloam_stalker 42")
	check(float(vis["crystal_golem"]["stride"]) == 36.0, "bug1: stride crystal_golem 36")
	check(float(vis["dread_miner"]["stride"]) == 36.0, "bug1: stride dread_miner 36")
	check(float(vis["abyss_reaver"]["stride"]) == 44.0, "bug1: stride abyss_reaver 44")
	# Живой монстр: _ready() должен задать FLOATING и прогнать stride в визуал.
	var mon = MonsterScript.new()
	mon.monster_id = "shadow_hound"
	mon.max_hp = 75
	mon.hp = 75
	mon.zone_id = "village"
	add_child(mon)
	await _wait(3)
	check(mon.motion_mode == CharacterBody2D.MOTION_MODE_FLOATING, "bug1: motion_mode FLOATING у живого монстра")
	check(mon.is_in_group("monsters"), "bug1: монстр в группе monsters")
	var vis_node = mon.get("_visual")
	check(vis_node != null and float(vis_node.get("stride_px")) == 40.0, "bug1: stride_px 40 дошёл до визуала")
	mon.queue_free()
	await _wait(2)

	# ---------- Баг 4: dig_stone на mine_depth_4/5 ----------
	# Предусловие бага: surface-пул на этих ярусах пуст.
	check(CatalogOresSurfacePack.get_ores_for_zone("mine_depth_4", 6).is_empty(), "bug4: surface-пул mine_depth_4 пуст (предусловие)")
	check(CatalogOresSurfacePack.get_ores_for_zone("mine_depth_5", 6).is_empty(), "bug4: surface-пул mine_depth_5 пуст (предусловие)")
	# Deep-пул с тиром 6 непуст на обоих ярусах.
	var deep4: Array[String] = CatalogOresDeepPack.get_deep_ores_for_zone("mine_depth_4", 6)
	var deep5: Array[String] = CatalogOresDeepPack.get_deep_ores_for_zone("mine_depth_5", 6)
	check(deep4.size() >= 8, "bug4: deep-пул mine_depth_4 >= 8 руд")
	check(deep5.size() >= 2, "bug4: deep-пул mine_depth_5 >= 2 руд")
	check(deep4.has("ore_deep_meteor_iron"), "bug4: meteor_iron в deep-пуле 4 яруса")
	check(deep5.has("ore_deep_ignis_ore"), "bug4: ignis_ore в deep-пуле 5 яруса")
	# Кирка tier 6 в сумку, чтобы _find_best_pickaxe дал тир 6.
	Inventory.add_item("pick_deep_lantern_pro", 1)
	var src := CatalogWorldSources.new()
	src.bind(m)
	add_child(src)
	await _wait(2)
	# Реальный вызов _on_dig_stone_broken 60 раз на каждом ярусе.
	# Шанс 0.45 + 0.30 (кирка) = 0.75 на вызов; 0 успехов за 60 вызовов практически невозможно.
	var before4 := _deep_count(deep4)
	var before5 := _deep_count(deep5)
	var before_surface := _surface_count()
	for i in 60:
		src._on_dig_stone_broken("mine_depth_4", Vector2i(10, 10), {})
	for i in 60:
		src._on_dig_stone_broken("mine_depth_5", Vector2i(10, 10), {})
	var got4: int = _deep_count(deep4) - before4
	var got5: int = _deep_count(deep5) - before5
	check(got4 > 0, "bug4: dig_stone на mine_depth_4 дал глубокие руды (%d)" % got4)
	check(got5 > 0, "bug4: dig_stone на mine_depth_5 дал глубокие руды (%d)" % got5)
	check(_surface_count() == before_surface, "bug4: на 4-5 ярусах не выпало surface-руд (пул только deep)")
	src.queue_free()

	# ---------- Баг 5: остаток DoT ----------
	var cd := CombatDamage.new(100, 0)
	check(cd.apply_status(CombatStatusData.StatusEffect.POISON, 10.0, 10.0), "bug5: apply_status POISON")
	# Тик 0.7 с: один тик 5 урона, остаток аккумулятора 0.2 (старый код обнулял в 0.0).
	var dmg1: int = cd.tick_statuses(0.7)
	check(dmg1 == 5, "bug5: первый тик 0.7с дал 5 урона")
	check(absf(float(cd.get("_status_tick_accum")) - 0.2) < 0.001, "bug5: остаток аккумулятора 0.2 после первого тика")
	check(cd.get_hp() == 95, "bug5: hp 95 после первого тика")
	# Тик 0.4 с: 0.2 + 0.4 = 0.6 >= 0.5 — второй тик. Со старым кодом вернулось бы 0.
	var dmg2: int = cd.tick_statuses(0.4)
	check(dmg2 == 5, "bug5: второй тик 0.4с дал 5 урона за счёт остатка")
	check(absf(float(cd.get("_status_tick_accum")) - 0.1) < 0.001, "bug5: остаток аккумулятора 0.1 после второго тика")
	check(cd.get_hp() == 90, "bug5: hp 90 после второго тика")
	# Маленький тик без накопления — тика нет, остаток копится.
	var cd2 := CombatDamage.new(100, 0)
	cd2.apply_status(CombatStatusData.StatusEffect.POISON, 10.0, 10.0)
	check(cd2.tick_statuses(0.3) == 0, "bug5: тик 0.3с без накопления — урона нет")
	check(absf(float(cd2.get("_status_tick_accum")) - 0.3) < 0.001, "bug5: остаток 0.3 копится без тика")


func _deep_count(ids: Array[String]) -> int:
	var n := 0
	for id in ids:
		n += Inventory.get_count(id)
	return n


func _surface_count() -> int:
	var n := 0
	for id in CatalogOresSurfacePack.get_ores_for_zone("mine", 6):
		n += Inventory.get_count(id)
	return n
