extends Node
## Этап 3 аудита: атака сквозь стены, коллизия стен, респавн монстров/узлов
## по дням, день/сон, все 44 портала, диалоги/торговля всех NPC.
## Живой проект, main.tscn.
## Запуск: godot --headless --path . res://tests/stage3_audit_probe.tscn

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


## Ждать реальное время (таймер работает и на паузе GamePause):
## сон теперь — кат-сцена 3.4 с, перемотка — в midpoint (1.7 с).
func _wait_sec(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _cell_of(pos: Vector2) -> Vector2i:
	return Vector2i(int(pos.x / 32.0), int(pos.y / 32.0))


func _find_wall_triple(main: Node) -> Array:
	var size: Vector2i = main.current_bounds.size
	for y in range(1, size.y - 1):
		for x in range(1, size.x - 2):
			var a := Vector2i(x, y)
			var b := Vector2i(x + 1, y)
			var c := Vector2i(x + 2, y)
			if not main._grid_walls.has(a) and main._grid_walls.has(b) and not main._grid_walls.has(c):
				return [a, b, c]
	return []


func _run() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	add_child(main)
	await _wait(5)

	# ---------- 1. Атака сквозь стены ----------
	main.load_zone("village", Vector2i(18, 56))
	await _wait(3)
	var triple := _find_wall_triple(main)
	check(not triple.is_empty(), "s3 wall: found floor-wall-floor triple in village")
	if not triple.is_empty():
		var a: Vector2i = triple[0]
		var b: Vector2i = triple[1]
		var c: Vector2i = triple[2]
		main.player.global_position = main.cell_center(a)
		await _wait(2)
		var m = main._spawn_monster(c, "shadow_hound", "audit_wall_hound")
		await _wait(2)
		var dist: float = main.player.global_position.distance_to(m.global_position)
		var hp0: int = m.hp
		main.player.try_attack()
		await _wait(2)
		print("S3 attack through wall: dist=%.1f (range 84) monster hp %d -> %d (wall at %s)" % [dist, hp0, m.hp, b])
		check(m.hp == hp0, "s3 attack through wall BLOCKED: monster behind wall takes no damage")
		m.queue_free()
		# контроль: открытый сосед без стены — тот же удар бьёт (механика жива)
		var open_n := Vector2i(-1, -1)
		for nb in [Vector2i(a.x - 1, a.y), Vector2i(a.x, a.y - 1), Vector2i(a.x, a.y + 1), Vector2i(a.x + 1, a.y)]:
			if not main._grid_walls.has(nb):
				open_n = nb
				break
		check(open_n.x >= 0, "s3 attack control: found open neighbour cell")
		if open_n.x >= 0:
			var m2 = main._spawn_monster(open_n, "shadow_hound", "audit_open_hound")
			await _wait(2)
			var hp2: int = m2.hp
			await _wait(30) # кулдаун удара 0.45 с после первого (сквозь стену) удара
			main.player.try_attack()
			await _wait(2)
			print("S3 attack open field: monster hp %d -> %d" % [hp2, m2.hp])
			check(m2.hp < hp2, "s3 attack control: open-field hit still deals damage")
			m2.queue_free()

		# ---------- 2. Коллизия: герой не входит в стену ----------
		main.player.global_position = main.cell_center(a)
		await _wait(2)
		Input.action_press("move_right")
		for i in 40:
			await get_tree().physics_frame
		Input.action_release("move_right")
		await _wait(2)
		var pcell := _cell_of(main.player.global_position)
		print("S3 wall collision: player cell %s (wall %s), x=%.1f" % [pcell, b, main.player.global_position.x])
		check(pcell != b, "s3 collision: hero never enters wall cell")
		check(main.player.global_position.x < float(b.x * 32 + 16), "s3 collision: hero centre stays west of wall cell centre")

	# ---------- 3. Респавн монстра через 7 дней ----------
	main.load_zone("hound_forest", Vector2i(2, 35))
	await _wait(3)
	var hounds := get_tree().get_nodes_in_group("monsters")
	check(not hounds.is_empty(), "s3 respawn: hounds present in hound_forest")
	if not hounds.is_empty():
		var h = hounds[0]
		var sid := String(h.get("spawn_id"))
		main.on_monster_killed(h)
		await _wait(2)
		check(not ZoneState.is_available("hound_forest", sid), "s3 respawn: killed hound unavailable same day")
		ZoneState.on_new_day(main.game_day + 1)
		check(not ZoneState.is_available("hound_forest", sid), "s3 respawn: still dead after 1 day")
		ZoneState.on_new_day(main.game_day + 2)
		check(not ZoneState.is_available("hound_forest", sid), "s3 respawn: still dead after 2 days")
		ZoneState.on_new_day(main.game_day + 6)
		check(not ZoneState.is_available("hound_forest", sid), "s3 respawn: still dead after 6 days")
		ZoneState.on_new_day(main.game_day + 7)
		check(ZoneState.is_available("hound_forest", sid), "s3 respawn: alive again after 7 days")
		main.load_zone("hound_forest", Vector2i(2, 35))
		await _wait(3)
		var back := false
		for mm in get_tree().get_nodes_in_group("monsters"):
			if String(mm.get("spawn_id")) == sid:
				back = true
		check(back, "s3 respawn: hound re-spawned in zone after 7 days")

	# ---------- 4. Респавн узла через 1 день ----------
	var dep: Dictionary = GuildData.DEPOSITS["forest"][0]
	var nsid := "%s:%d:%d" % [dep["type"], dep["x"], dep["y"]]
	ZoneState.register_zone("forest", [{"id": nsid, "kind": "node", "charges": 1}])
	ZoneState.mark_gathered("forest", nsid, main.game_day)
	check(not ZoneState.is_available("forest", nsid), "s3 node: gathered node unavailable same day")
	ZoneState.on_new_day(main.game_day + 1)
	check(ZoneState.is_available("forest", nsid), "s3 node: available again after 1 day")
	main.load_zone("forest", Vector2i(2, 35))
	await _wait(3)
	var node_back := false
	for n in main.world.get_children():
		if str(n.get("spawn_id")) == nsid:
			node_back = true
	check(node_back, "s3 node: node re-appears in zone after 1 day")

	# ---------- 5. День/сон: ровно +1 день ----------
	TimeSystem.advance(720)
	var day0 := TimeSystem.get_day()
	main._rest_at_bed()
	# Сон — кат-сцена 3.4 с, перемотка — в midpoint (1.7 с).
	await _wait_sec(2.2)
	print("S3 sleep: day %d -> %d" % [day0, TimeSystem.get_day()])
	check(TimeSystem.get_day() == day0 + 1, "s3 sleep: exactly +1 day (was the double-advance bug)")

	# ---------- 6. Порталы: все живые ----------
	# Подготовка игрока под ворота (часть 2): аудит проверяет ПРОВОДКУ
	# порталов через живой request_zone_change, а ворота намеренно блокируют
	# неподготовленного игрока (это отдельно проверяет gates_probe). Без
	# подготовки три перехода падали бы по дизайну, а не из-за проводки:
	# ash_wastes→gloam_approach, gloam_approach→ash_wastes,
	# gloam_grove→abyss_approach (диагностика _diag_portals). После цикла
	# сданные квесты откатываем, чтобы секция 7 шла в исходном состоянии.
	main.set_player_hp(main.player_max_hp)
	main.gold = 100000
	main.guild_system.guild_points = 6000
	main.guild_system._check_rank_up()
	main._sync_guild_mirror()
	# Сданных story_01..07: публичного «сдать» у StoryQuests нет — помечаем
	# напрямую (только для пробы; сама цепочка доказана проходимой в gates_probe).
	for qid in ["story_01", "story_02", "story_03", "story_04", "story_05", "story_06", "story_07"]:
		StoryQuests._completed[qid] = true
	for iid in ["torch_resin", "lantern_miner", "pickaxe_wood", "pickaxe_iron", "pickaxe_steel"]:
		Inventory.add_item(iid, 1)
	await _wait(2)
	print("S3 portals setup: rank %s, completed %s, torch %d lantern %d" % [
		main.guild_system.current_rank, StoryQuests.get_completed_ids(),
		Inventory.get_count("torch_resin"), Inventory.get_count("lantern_miner")])
	var portal_data_ok := true
	var portal_live_ok := true
	var portal_fails: Array[String] = []
	for key in main.PORTAL_LINKS.keys():
		var parts := String(key).split(":")
		var zone_id: String = parts[0]
		var portal_id: String = parts[1]
		var found := false
		for o in MapLayout.get_zone_objects(String(main.LAYOUT_KEYS[zone_id])):
			if String(o.get("type", "")) == portal_id:
				found = true
		if not found:
			portal_data_ok = false
			portal_fails.append("no object %s" % key)
		var dest: Array = main.PORTAL_LINKS[key]
		var target_zone: String = dest[0]
		var arrival: Vector2i = dest[1]
		main.set_player_hp(main.player_max_hp)
		main.request_zone_change(target_zone, arrival)
		await _wait(4)
		if main.current_zone != target_zone:
			portal_live_ok = false
			portal_fails.append("live %s -> %s failed (at %s)" % [key, target_zone, main.current_zone])
		elif _cell_of(main.player.global_position) != arrival:
			portal_live_ok = false
			portal_fails.append("arrival %s cell %s != %s" % [key, _cell_of(main.player.global_position), arrival])
	print("S3 portals: fails (%d):" % portal_fails.size())
	for f in portal_fails:
		print("  S3 portal fail: " + f)
	check(portal_data_ok, "s3 portals: all %d links have a portal object in source zone" % main.PORTAL_LINKS.size())
	check(portal_live_ok, "s3 portals: all %d live transitions land on target+arrival" % main.PORTAL_LINKS.size())
	for qid in ["story_01", "story_02", "story_03", "story_04", "story_05", "story_06", "story_07"]:
		StoryQuests._completed.erase(qid)
	for iid in ["torch_resin", "lantern_miner", "pickaxe_wood", "pickaxe_iron", "pickaxe_steel"]:
		Inventory.remove_item(iid, 1)

	# ---------- 7. Диалоги/торговля всех NPC ----------
	main.load_zone("village", Vector2i(18, 56))
	await _wait(3)
	main.gold = 100000
	main.guild_system.guild_points = 6000
	main.guild_system._check_rank_up()
	main._sync_guild_mirror()
	await _wait(2)
	# talk_to_npc возвращает false без сюжета — это by design: обычную панель
	# показывает вызывающий (handle_interaction). Проверяем полный путь.
	# У каждого NPC свой тип окна: у старосты — сюжетный диалог (_dlg2),
	# у Марты — окно торговли, у остальных — окно станций (StationWindow),
	# у старосты — сюжетный диалог.
	var npc_actions := {"elder": "elder", "edward": "guild_master", "marta": "trader", "tom": "villager", "anna": "villager_c", "oleg": "villager_a", "boris": "villager_b"}
	for npc in ["elder", "edward", "marta", "tom", "anna", "oleg", "boris"]:
		main.handle_interaction(String(npc_actions[npc]))
		await _wait(2)
		var opened := false
		if npc == "elder":
			opened = main.hud != null and main.hud.is_dialogue_active()
		elif npc == "marta":
			opened = main._trade_window != null and main._trade_window.visible
		else:
			var _sw = main.get("_station_window")
			opened = _sw != null and _sw.is_open()
		check(opened, "s3 npc: handle_interaction(%s/%s) opens its window" % [npc, npc_actions[npc]])
		if main._trade_window != null and main._trade_window.visible:
			main._trade_window.close()
			await _wait(1)
		if main.hud and main.hud.is_panel_open():
			main.hud.close_panels(true)
			await _wait(1)
		var _sw2 = main.get("_station_window")
		if _sw2 != null and _sw2.is_open():
			_sw2.close_window()
			await _wait(1)
		if main.hud and main.hud.is_dialogue_active():
			main.hud.close_panels(true)
			await _wait(1)
	for mid in ["marta", "tom", "anna", "oleg", "boris"]:
		var items: Array = Merchants.get_shop_items(StringName(mid), 6)
		check(not items.is_empty(), "s3 trade: %s shop non-empty at rank S" % mid)
		var bought := false
		for it in items:
			var iid := String(it.get("id", ""))
			if iid == "" or not Merchants.can_merchant_buy_item(StringName(mid), StringName(iid)):
				continue
			var gold_before: int = main.gold
			Events.trade_buy_requested.emit(StringName(mid), StringName(iid))
			await _wait(2)
			if Inventory.get_count(iid) < 1:
				continue
			check(main.gold < gold_before, "s3 trade: bought %s from %s (gold %d->%d)" % [iid, mid, gold_before, main.gold])
			Events.trade_sell_requested.emit(StringName(mid), StringName(iid))
			await _wait(2)
			check(Inventory.get_count(iid) == 0, "s3 trade: sold %s back to %s" % [iid, mid])
			bought = true
			break
		check(bought, "s3 trade: %s buy+sell cycle works" % mid)
