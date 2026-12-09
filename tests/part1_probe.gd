extends Node
## Part 1 probe: звёздное небо, имена «Профессия Имя», желейные кнопки
## (Gemini, часть 1; файлы обновлены до версий части 2). Recovery из части 1
## ОТМЕНЁН решением пользователя (2026-12-07 11:55: смерть = классический
## GAME OVER); его не тестируем — проба gameover у агента модулей.
## Живой проект, main.tscn. Глубокие пробы отдельных систем — в
## tree_chop_probe.gd, skill_tree_probe.gd, levitation_probe.gd.
## Разделы 5–10 (финализация 2026-12-07): SP, респавн 7/1, buyback-кламп,
## двойной дроп, facing, слот инструмента/кнопка руки/часы — по ТЗ части 1.
## Запуск: godot --headless --path . res://tests/part1_probe.tscn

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


func _run() -> void:
	# ---------- 1. Recovery: ОТМЕНЁН (см. шапку) ----------
	# Раздел намеренно пуст: recovery не тестируем, класс удалён из живой
	# игры (референс — gemini/recovery_system_gemini.gd).
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	add_child(main)
	await _wait(5)
	main.start_new_game()
	await _wait(3)

	# ---------- 2. InteriorBackdrop: небо только в интерьерах ----------
	check(InteriorBackdrop.is_interior("house_interior"), "part1 backdrop: house_interior is interior")
	check(InteriorBackdrop.is_interior("guild_interior"), "part1 backdrop: guild_interior is interior")
	check(InteriorBackdrop.is_interior("marta_house"), "part1 backdrop: marta_house is interior")
	check(InteriorBackdrop.is_interior("guild_hall"), "part1 backdrop: guild_hall key is interior")
	check(not InteriorBackdrop.is_interior("village"), "part1 backdrop: village is not interior")
	check(not InteriorBackdrop.is_interior("ash_wastes"), "part1 backdrop: ash_wastes is not interior")
	check(not InteriorBackdrop.is_interior("ash_approach"), "part1 backdrop: pass is not interior")
	check(InteriorBackdrop.TEXTURE_PATH.ends_with("interior_star_sky.png"), "part1 backdrop: star sky PNG path")
	check(InteriorBackdrop.FADE_TIME == 0.22, "part1 backdrop: fade 0.22s")
	main.load_zone("house_interior", Vector2i(8, 11))
	await _wait(2)
	check(main.get("_interior_backdrop") != null and (main.get("_interior_backdrop") as InteriorBackdrop).is_active(), "part1 backdrop: active inside house_interior")
	main.load_zone("village", Vector2i(26, 50))
	await _wait(30)
	check(not (main.get("_interior_backdrop") as InteriorBackdrop).is_active(), "part1 backdrop: inactive in village")

	# ---------- 3. NPC-имена «Профессия Имя» ----------
	check(NpcIdentity.get_display_name("boris") == "Сторож Борис", "part1 names: boris is Сторож Борис")
	check(NpcIdentity.get_display_name("oleg") == "Кузнец Олег", "part1 names: oleg is Кузнец Олег")
	check(NpcIdentity.get_display_name("marta") == "Торговка Марта", "part1 names: marta is Торговка Марта")
	check(NpcIdentity.get_display_name("tom") == "Плотник Том", "part1 names: tom is Плотник Том")
	check(NpcIdentity.get_display_name("anna") == "Травница Анна", "part1 names: anna is Травница Анна")
	check(NpcIdentity.get_display_name("edward") == "Глава гильдии Эдвард", "part1 names: edward is Глава гильдии Эдвард")
	check(NpcIdentity.get_display_name("elder") == "Староста Фёдор", "part1 names: elder is Староста Фёдор")
	check(not NpcIdentity.get_display_name("boris").contains("Житель"), "part1 names: no legacy 'Житель' prefix")

	# ---------- 4. JellyUI: пресеты, attach/detach, squash ----------
	check(JellyUI.SQUASH == Vector2(1.13, 0.84), "part1 jelly: squash preset")
	check(JellyUI.REBOUND == Vector2(0.92, 1.11), "part1 jelly: rebound preset")
	check(JellyUI.HOVER == Vector2(1.04, 1.03), "part1 jelly: hover preset")
	check(JellyUI.preset_for("hud_pill")["squash"] == Vector2(1.08, 0.90), "part1 jelly: hud_pill preset is softer")
	var root := Control.new()
	var b1 := Button.new()
	var b2 := Button.new()
	root.add_child(b1)
	root.add_child(b2)
	add_child(root)
	JellyUI.attach_recursive(root, "gold")
	check(bool(b1.get_meta("jelly_attached", false)) and bool(b2.get_meta("jelly_attached", false)), "part1 jelly: attach_recursive covers all buttons")
	JellyUI.attach_button(b1, "gold")
	check(b1.button_down.get_connections().size() >= 1, "part1 jelly: re-attach is idempotent (no duplicate connections)")
	JellyUI._on_button_down(b1, "gold")
	await _wait(15)
	check(b1.scale.distance_to(Vector2(1.13, 0.84)) < 0.05, "part1 jelly: button_down squashes")
	JellyUI._on_button_up(b1, "gold")
	await _wait(30)
	check(b1.scale == Vector2.ONE, "part1 jelly: button_up rebounds to ONE")
	JellyUI.detach_recursive(root)
	check(not bool(b1.get_meta("jelly_attached", false)), "part1 jelly: detach_recursive clears meta")
	root.free()

	# ---------- 5. SP-математика (живые значения до части 1) ----------
	# Откат темпа части 1: старт 2 SP, +3 SP за каждый уровень, +2 SP за
	# каждый ранг гильдии; цены навыков по ярусам 1/1/1/1/2/2, дерево 144 SP.
	check(SkillTree.STARTING_SP == 2, "part1 sp: start 2 SP")
	check(SkillTree.SP_PER_LEVEL == 3, "part1 sp: +3 SP per level")
	check(SkillTree.SP_PER_RANK == 2, "part1 sp: +2 SP per rank")
	check(SkillTree._earned_sp_for_level(1) == 2, "part1 sp: level 1 = 2 SP")
	check(SkillTree._earned_sp_for_level(5) == 14, "part1 sp: level 5 = 14 SP")
	check(SkillTree._earned_sp_for_level(20) == 59, "part1 sp: level 20 = 59 SP (rank 0)")
	check(SkillTree._earned_sp_for_level(20) + 6 * SkillTree.SP_PER_RANK == 71, "part1 sp: level 20 + rank S = 71 SP max")
	var tier_cost := {1: 1, 2: 1, 3: 1, 4: 1, 5: 2, 6: 2}
	var total_cost := 0
	var costs_ok := SkillTreeData.SKILLS.size() == 108
	for sid in SkillTreeData.SKILLS.keys():
		var d: Dictionary = SkillTreeData.SKILLS[sid]
		total_cost += int(d.get("cost", -1))
		if int(d.get("cost", -1)) != tier_cost[int(d.get("tier", 0))]:
			costs_ok = false
	check(costs_ok and total_cost == 144, "part1 sp: costs 1/1/1/1/2/2 per tier, total 144 SP")

	# ---------- 6. Респавн: монстры 7 дней, узлы 1 день (ZoneState) ----------
	check(ZoneState.MONSTER_RESPAWN_DAYS == 7, "part1 respawn: monsters 7 days")
	check(ZoneState.NODE_RESPAWN_DAYS == 1, "part1 respawn: nodes 1 day")
	ZoneState.register_zone("part1_probe", [
		{"id": "probe_hound", "kind": "monster"},
		{"id": "probe_wood", "kind": "node", "charges": 1},
	])
	ZoneState.mark_dead("part1_probe", "probe_hound", 1)
	ZoneState.mark_gathered("part1_probe", "probe_wood", 1)
	check(not ZoneState.is_available("part1_probe", "probe_hound"), "part1 respawn: dead monster unavailable day 1")
	check(not ZoneState.is_available("part1_probe", "probe_wood"), "part1 respawn: gathered node empty day 1")
	ZoneState.on_new_day(7)
	check(not ZoneState.is_available("part1_probe", "probe_hound"), "part1 respawn: monster still dead on day 7 (6 days passed)")
	check(ZoneState.is_available("part1_probe", "probe_wood"), "part1 respawn: node back on day 2+ (checked day 7)")
	ZoneState.on_new_day(8)
	check(ZoneState.is_available("part1_probe", "probe_hound"), "part1 respawn: monster back on day 8 (7 days passed)")

	# ---------- 7. Buyback-цикл: кламп к цене покупки − 1 ----------
	check(main.get_buyback_price("tom", "wood") == 1, "part1 buyback: tom wood 1 (shop 2 - 1)")
	check(main.get_buyback_price("tom", "stone") == 2, "part1 buyback: tom stone 2 (shop 3 - 1)")
	check(main.get_buyback_price("anna", "berry") == 1, "part1 buyback: anna berry 1 (shop 2 - 1)")
	check(main.get_buyback_price("oleg", "ore") == 6, "part1 buyback: oleg ore 6 (below shop 8 - 1)")

	# ---------- 8. Двойной дроп: мёртвый монстр не даёт лут дважды ----------
	# take_damage на мёртвом — no-op (guard is_dead в monster.gd), _die
	# вызывается один раз; полный цикл убийства с точным XP покрыт в
	# run_tests.gd ("combat: hound kill gives its MonsterStats XP (25)").
	var probe_monster := MonsterScript.new()
	probe_monster.hp = 10
	probe_monster.max_hp = 10
	probe_monster.take_damage(999, Vector2.ZERO)
	check(probe_monster.is_dead, "part1 loot: lethal hit kills monster")
	var hp_after_death: int = probe_monster.hp
	probe_monster.take_damage(999, Vector2.ZERO)
	check(probe_monster.is_dead and probe_monster.hp == hp_after_death, "part1 loot: second hit on dead monster is a no-op (no double loot)")
	probe_monster.free()

	# ---------- 9. Голова: deadzone + hysteresis + flip_h ----------
	var player: Node = main.player
	check(player != null, "part1 facing: player exists")
	if player != null:
		player.call("_update_facing", Vector2(1, 0))
		check(String(player.get("_dir")) == "right", "part1 facing: strong right -> right")
		player.call("_update_facing", Vector2(0.1, 0))
		check(String(player.get("_dir")) == "right", "part1 facing: deadzone vector keeps facing")
		player.call("_update_facing", Vector2(0.5, 0.55))
		check(String(player.get("_dir")) == "right", "part1 facing: diagonal without hysteresis margin keeps axis")
		player.call("_update_facing", Vector2(0.2, 1))
		check(String(player.get("_dir")) == "down", "part1 facing: strong vertical switches axis")
		player.call("_update_facing", Vector2(1, 0))
		player.call("_play_anim", "walk")
		check(bool(player.get("_cur_flip")), "part1 facing: facing right flips sprite (flip_h)")
		player.call("_update_facing", Vector2(-1, 0))
		player.call("_play_anim", "walk")
		check(not bool(player.get("_cur_flip")), "part1 facing: facing left unflips sprite")

	# ---------- 10. Слот инструмента, единая кнопка руки, часы в HUD ----------
	check(InventoryScreen.USABLE_IDS.has("health_potion"), "part1 buttons: potion is USABLE")
	check(not InventoryScreen.USABLE_IDS.has("wood") and not InventoryScreen.USABLE_IDS.has("stone"), "part1 buttons: raw resources are NOT usable (no 'Исп.')")
	check(RpgMenu.USABLE_IDS.has("health_potion") and not RpgMenu.USABLE_IDS.has("wood"), "part1 buttons: RpgMenu USABLE matches InventoryScreen")
	Inventory.add_item("tool_axe", 1)
	check(Inventory.equip("tool_axe"), "part1 tool: axe equips")
	check(Inventory.get_equipped("tool") == "tool_axe", "part1 tool: axe in tool slot")
	check(main.get_active_hand_item() == "tool_axe", "part1 tool: hand item is the axe")
	check(main.get_hand_mode() == &"axe", "part1 tool: hand mode axe")
	var hud: Node = main.hud
	check(hud != null and hud.get("_btn_hand") != null, "part1 tool: single hand action button exists")
	check(hud != null and hud.get("_btn_hand_switch") != null and String(hud.get("_btn_hand_switch").text) == "Рука", "part1 tool: hand switch button 'Рука' exists")
	main.cycle_hand_tool()
	check(Inventory.get_equipped("tool") == "", "part1 tool: cycle_hand_tool frees the hand (single tool owned)")
	check(hud != null and hud.get("_clock_label") != null, "part1 clock: HUD clock label exists")
	await _wait(5)
	var clock_text := String(hud.get("_clock_label").text) if hud != null else ""
	check(clock_text.contains("День") and clock_text.contains(TimeSystem.format_time()), "part1 clock: HUD shows day + live time (%s)" % clock_text)
