extends Node
## Проба пакета «чат с девами» (фаза 5), часть 2 — дома, удар, обмен:
## расписание домов get_active_zone_for_maiden (час через TimeSystem),
## удар через Events.maiden_hit_requested (только серверная часть, БЕЗ хука
## player.gd): доверие −1 (мин. 0), offended_day, retreat_home (walk_to),
## повтор в тот же день не снижает доверие, _get_day_state;
## share_items из _build_panel_actions (дева ОТДАЁТ предмет игроку — так
## написано в живом коде: Inventory.add_item; предмет НЕ уходит из сумки),
## подарок -> gifts_received, mood_label, save/load (activity_day,
## offended_day, chat, pending_suggestion).
## LLM-вызовы в сеть НЕ делаются. Тестовый ключ не нужен.
## Тестовые ai_memory.json / ai_llm_config.json удаляются в начале и в конце.
## Запуск: godot --headless --path . res://tests/maidens_homes_hit_probe.tscn

const MEMORY_PATH: String = "user://ai_memory.json"
const LLM_CONFIG_PATH: String = "user://ai_llm_config.json"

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


func _protect(main: Node) -> void:
	main.set_player_hp(int(main.get("player_max_hp")))
	var player: Node = main.get("player") as Node
	if player != null:
		var combat: Variant = player.get("_combat")
		if combat != null and combat.has_method("grant_invuln"):
			combat.grant_invuln(300.0)


func _delete_test_files() -> void:
	if FileAccess.file_exists(MEMORY_PATH):
		DirAccess.remove_absolute(MEMORY_PATH)
	if FileAccess.file_exists(LLM_CONFIG_PATH):
		DirAccess.remove_absolute(LLM_CONFIG_PATH)


func _find_action(actions: Array, needle: String) -> Dictionary:
	for a_var: Variant in actions:
		var a: Dictionary = a_var
		if String(a.get("label", "")).contains(needle):
			return a
	return {}


func _find_actions(actions: Array, needle: String) -> Array:
	var out: Array = []
	for a_var: Variant in actions:
		var a: Dictionary = a_var
		if String(a.get("label", "")).contains(needle):
			out.append(a)
	return out


func _finish_dialogue(dlg2: Node) -> bool:
	var guard := 0
	while dlg2 != null and dlg2.is_active() and guard < 80:
		guard += 1
		if bool(dlg2.get("_typing")):
			dlg2.call("_complete_line")
		else:
			dlg2.call("_next_line")
		await _wait(1)
	return dlg2 == null or not dlg2.is_active()


func _actor_mode(ai, maiden_id: String) -> Dictionary:
	var actors: Dictionary = ai.get("_actors") as Dictionary
	if not actors.has(maiden_id):
		return {}
	return Dictionary(actors[maiden_id])


func _run() -> void:
	TimeSystem.frozen = true
	_delete_test_files()
	check(not FileAccess.file_exists(MEMORY_PATH) and not FileAccess.file_exists(LLM_CONFIG_PATH),
		"homes setup: тестовые ai_memory.json / ai_llm_config.json удалены перед стартом")

	var main = _spawn_main()
	await _wait(5)
	main.start_new_game()
	await _wait_sec(0.5)
	TimeSystem.load_data({"day": 1, "hour": 10, "minute": 0})
	main.load_zone("forest_2", Vector2i(2, 35))
	await _wait_sec(0.8)
	_protect(main)

	var maidens: Node = main.get("forest_maidens") as Node
	check(maidens != null, "homes setup: узел forest_maidens создан в main._ready")
	if maidens == null:
		_delete_test_files()
		return
	var mem = maidens.get("_memory")
	var ai = maidens.get("_ai")
	var hud: Node = main.get("hud") as Node
	var dlg2: Node = hud.get("_dlg2") as Node if hud != null else null
	check(mem != null and ai != null, "homes setup: _memory/_ai созданы")
	check(not _actor_mode(ai, "sylvia").is_empty(),
		"homes setup: Сильвия зарегистрирована в MaidenAI (зона forest_2 загружена)")
	if mem == null or ai == null:
		_delete_test_files()
		return

	# ---------- 1. данные расписания ----------
	var syl_hours: Array = ForestMaidensData.MAIDENS["sylvia"]["outdoors_hours"]
	var luna_hours: Array = ForestMaidensData.MAIDENS["luna"]["outdoors_hours"]
	var aur_hours: Array = ForestMaidensData.MAIDENS["aurelia"]["outdoors_hours"]
	check(Array(syl_hours) == [6, 20], "homes data: Сильвия outdoors_hours [6,20] (стало %s)" % str(syl_hours))
	check(Array(luna_hours) == [6, 21], "homes data: Луна outdoors_hours [6,21] (стало %s)" % str(luna_hours))
	check(Array(aur_hours) == [18, 7], "homes data: Аурелия outdoors_hours [18,7] — ночной график (стало %s)" % str(aur_hours))
	check(String(ForestMaidensData.MAIDENS["sylvia"]["house_zone"]) == "sylvia_house",
		"homes data: у Сильвии house_zone sylvia_house")
	check(String(ForestMaidensData.MAIDENS["luna"]["house_zone"]) == "luna_house",
		"homes data: у Луны house_zone luna_house")
	check(String(ForestMaidensData.MAIDENS["aurelia"]["house_zone"]) == "aurelia_house",
		"homes data: у Аурелии house_zone aurelia_house")
	# Живой факт: интерьеров домов дев в MapLayout НЕТ — ветка «домой на ночь»
	# в get_active_zone_for_maiden пока недостижима, дева остаётся в лесу.
	var no_interiors: bool = (not MapLayout.ZONE_SIZES.has("sylvia_house_interior")
		and not MapLayout.ZONE_SIZES.has("luna_house_interior")
		and not MapLayout.ZONE_SIZES.has("aurelia_house_interior"))
	check(no_interiors,
		"homes data: в MapLayout.ZONE_SIZES НЕТ интерьеров домов дев — ночная ветка расписания пока недостижима")

	# ---------- 2. расписание: ночь (23:00) ----------
	TimeSystem.load_data({"day": 1, "hour": 23, "minute": 0})
	check(int(TimeSystem.now().get("hour", -1)) == 23, "homes night: TimeSystem показывает час 23")
	check(String(maidens.call("get_active_zone_for_maiden", "sylvia")) == "forest_2",
		"homes night: Сильвия в 23:00 — forest_2 (интерьера нет, остаётся в лесу)")
	check(String(maidens.call("get_active_zone_for_maiden", "luna")) == "hound_forest",
		"homes night: Луна в 23:00 — hound_forest (интерьера нет, остаётся в лесу)")
	# Аурелия ночью (23 в окне [18,7] с переносом через полночь) — на улице по самому расписанию.
	check(String(maidens.call("get_active_zone_for_maiden", "aurelia")) == "gloam_grove",
		"homes night: Аурелия в 23:00 — gloam_grove (23 внутри её ночного окна [18,7])")
	check(String(maidens.call("get_active_zone_for_maiden", "nope")) == "",
		"homes night: неизвестная дева — пустая зона")

	# ---------- 3. расписание: день (12:00) ----------
	TimeSystem.load_data({"day": 1, "hour": 12, "minute": 0})
	check(int(TimeSystem.now().get("hour", -1)) == 12, "homes day: TimeSystem показывает час 12")
	check(String(maidens.call("get_active_zone_for_maiden", "sylvia")) == "forest_2",
		"homes day: Сильвия в 12:00 — forest_2 (день, на улице)")
	check(String(maidens.call("get_active_zone_for_maiden", "luna")) == "hound_forest",
		"homes day: Луна в 12:00 — hound_forest (день, на улице)")
	# Аурелия днём (12 вне окна [18,7]) должна быть дома — но интерьера нет,
	# поэтому живой код возвращает лес. Это задокументированное ограничение,
	# а не ожидание «дома».
	check(String(maidens.call("get_active_zone_for_maiden", "aurelia")) == "gloam_grove",
		"homes day: Аурелия в 12:00 — gloam_grove (должна быть дома, но интерьера нет: fallback в лес)")

	# ---------- 4. удар: доверие −1, обида, retreat_home, день-состояние ----------
	maidens.call("load_data", {"trust": {"sylvia": 3}})
	check(maidens.call("get_trust", "sylvia") == 3, "hit setup: доверие Сильвии выставлено 3")
	Events.maiden_hit_requested.emit("sylvia", Vector2.ZERO)
	await _wait_sec(0.5)
	check(maidens.call("get_trust", "sylvia") == 2,
		"hit: доверие Сильвии 3 -> 2 после удара")
	check(int(mem.call("get_offended_day", "sylvia")) == TimeSystem.get_day(),
		"hit: offended_day == текущий день (%d)" % TimeSystem.get_day())
	var st: Dictionary = _actor_mode(ai, "sylvia")
	check(String(st.get("mode", "")) == "walk_to",
		"hit: retreat_home перевёл актёра в режим walk_to (стало «%s»)" % String(st.get("mode", "")))
	check(int(st.get("forced_wp", -1)) == 0,
		"hit: retreat_home — forced_wp 0 (домой, к waypoint 0)")
	check(String(maidens.call("_get_day_state", "sylvia", TimeSystem.get_day())) == "Обижена до завтра",
		"hit: _get_day_state == «Обижена до завтра»")
	check(String(mem.call("get_last_mood", "sylvia")) == "serious",
		"hit: настроение после удара — serious")
	check(dlg2.is_active(), "hit: реакция на удар (hit_react) показана диалогом")
	check(await _finish_dialogue(dlg2), "hit: диалог реакции докрутился")
	await _wait(3)
	hud.call("close_panels", true)
	await _wait(2)

	# ---------- 5. повторный удар в тот же день: доверие не падает снова ----------
	Events.maiden_hit_requested.emit("sylvia", Vector2.ZERO)
	await _wait_sec(0.5)
	check(maidens.call("get_trust", "sylvia") == 2,
		"hit repeat: второй удар в тот же день не снизил доверие (осталось 2)")
	check(int(mem.call("get_offended_day", "sylvia")) == TimeSystem.get_day(),
		"hit repeat: offended_day не изменился")
	check(String(maidens.call("_get_day_state", "sylvia", TimeSystem.get_day())) == "Обижена до завтра",
		"hit repeat: _get_day_state всё ещё «Обижена до завтра»")
	check(await _finish_dialogue(dlg2), "hit repeat: диалог обиды докрутился")
	await _wait(3)
	hud.call("close_panels", true)
	await _wait(2)

	# ---------- 6. удар при доверии 0: пол, обида всё равно ставится ----------
	TimeSystem.load_data({"day": 2, "hour": 10, "minute": 0})
	maidens.call("load_data", {"trust": {"sylvia": 0}})
	check(maidens.call("get_trust", "sylvia") == 0, "hit floor setup: доверие Сильвии 0")
	Events.maiden_hit_requested.emit("sylvia", Vector2.ZERO)
	await _wait_sec(0.5)
	check(maidens.call("get_trust", "sylvia") == 0,
		"hit floor: доверие не ушло ниже 0")
	check(int(mem.call("get_offended_day", "sylvia")) == 2,
		"hit floor: offended_day == 2 (новый день)")
	check(await _finish_dialogue(dlg2), "hit floor: диалог реакции докрутился")
	await _wait(3)
	hud.call("close_panels", true)
	await _wait(2)
	# Снять обиду для следующих секций (новый день + сброс памяти обиды).
	TimeSystem.load_data({"day": 3, "hour": 10, "minute": 0})
	mem.call("set_offended_day", "sylvia", 0)

	# ---------- 7. share_items: дева ОТДАЁТ предмет игроку (живой код) ----------
	maidens.call("load_data", {"trust": {"sylvia": 1}})
	var berry_before: int = Inventory.get_count("berry")
	var acts: Array = maidens.call("_build_panel_actions", main, "sylvia")
	var share_acts: Array = _find_actions(acts, "Попросить:")
	check(share_acts.size() == 2, "share: у Сильвии 2 действия обмена (стало %d)" % share_acts.size())
	var share_berry: Dictionary = _find_action(acts, "Попросить:")
	check(not share_berry.is_empty() and not bool(share_berry.get("disabled", true)),
		"share: обмен «Попросить: ягода» доступен при доверии 1")
	var potion_share: Dictionary = {}
	if share_acts.size() >= 2:
		potion_share = share_acts[1]
	check(not potion_share.is_empty() and bool(potion_share.get("disabled", false)),
		"share: второй обмен (зелье) закрыт при доверии 1 (нужно 2)")
	var facts_before: int = (mem.call("get_facts", "sylvia") as Array).size()
	(share_berry.get("action", Callable()) as Callable).call()
	await _wait(2)
	check(Inventory.get_count("berry") == berry_before + 2,
		"share: дева отдала 2 ягоды — в сумке стало %d (было %d)" % [Inventory.get_count("berry"), berry_before])
	check(int(mem.call("get_shared_day", "sylvia")) == TimeSystem.get_day(),
		"share: shared_day == сегодня (%d)" % TimeSystem.get_day())
	check(String(mem.call("get_last_mood", "sylvia")) == "wink",
		"share: настроение после обмена — wink")
	var facts_after: Array = mem.call("get_facts", "sylvia")
	check(facts_after.size() == facts_before + 1
		and String((facts_after[facts_after.size() - 1] as Dictionary).get("text", "")).contains("поделилась"),
		"share: обмен записал факт «поделилась…» в память")
	acts = maidens.call("_build_panel_actions", main, "sylvia")
	share_berry = _find_action(acts, "Попросить:")
	check(bool(share_berry.get("disabled", false)),
		"share: повторный обмен в тот же день недоступен")
	check(String(maidens.call("_get_maiden_inventory_summary", "sylvia")).contains("×2"),
		"share: сводка запасов девы содержит долю обмена ×2 («%s»)" % String(maidens.call("_get_maiden_inventory_summary", "sylvia")))

	# ---------- 8. подарок: gifts_received +1, ягода уходит из сумки ----------
	var gift_before: int = Inventory.get_count("berry")
	acts = maidens.call("_build_panel_actions", main, "sylvia")
	var gift_act: Dictionary = _find_action(acts, "Подарить:")
	check(not gift_act.is_empty() and not bool(gift_act.get("disabled", true)),
		"gift: кнопка подарка активна (ягода в сумке, доверие 1)")
	(gift_act.get("action", Callable()) as Callable).call()
	await _wait_sec(0.3)
	check(dlg2.is_active(), "gift: диалог-реакция на подарок открылся")
	check(await _finish_dialogue(dlg2), "gift: реакция на подарок докрутилась")
	check(maidens.call("get_trust", "sylvia") == 2,
		"gift: доверие 1 -> 2 после подарка")
	check(Inventory.get_count("berry") == gift_before - 1,
		"gift: ягода ушла из сумки (было %d, стало %d)" % [gift_before, Inventory.get_count("berry")])
	var gifts_rec: Dictionary = mem.call("get_gifts_received", "sylvia")
	check(int(gifts_rec.get("berry", 0)) == 1,
		"gift: gifts_received[berry] == 1 (стало %s)" % str(gifts_rec))
	check(String(maidens.call("_get_maiden_inventory_summary", "sylvia")).contains("подарков принято: 1"),
		"gift: сводка запасов содержит «подарков принято: 1» («%s»)" % String(maidens.call("_get_maiden_inventory_summary", "sylvia")))
	await _wait(3)
	hud.call("close_panels", true)
	await _wait(2)

	# ---------- 9. mood_label: непустая строка для каждой девы и настроения ----------
	for mid in ["sylvia", "luna", "aurelia"]:
		var all_labels := true
		for mood_var: Variant in (ForestMaidensData.MAIDENS[mid] as Dictionary)["expressions"].keys():
			if String(ForestMaidensData.mood_label(String(mood_var))).strip_edges() == "":
				all_labels = false
		check(all_labels, "mood: у %s все настроения имеют непустой mood_label" % mid)
		check(String(ForestMaidensData.mood_label(String(mem.call("get_last_mood", mid)))).strip_edges() != "",
			"mood: mood_label(last_mood) %s непустой" % mid)
	check(String(ForestMaidensData.mood_label("happy")) == "Радостна",
		"mood: mood_label(happy) == «Радостна»")
	check(String(ForestMaidensData.mood_label("unknown_mood")) == "Спокойна",
		"mood: mood_label(неизвестное) == «Спокойна» (fallback)")

	# ---------- 10. _get_day_state: остальные состояния дня ----------
	# День 4: подарка и благословения не было (подарок был в день 3, секция 8), обиды нет.
	check(String(maidens.call("_get_day_state", "sylvia", 4)) == "Открыта к общению",
		"day state: без событий дня — «Открыта к общению»")

	# ---------- 11. save/load: activity_day, offended_day, chat, pending ----------
	mem.call("record_chat", "sylvia", "player", "маркер-дом-123", 3)
	mem.call("set_pending_suggestion", "sylvia", "rest", "Отдохни у костра", 3)
	mem.call("set_offended_day", "sylvia", 3)
	mem.call("save_memory")
	maidens.call("load_data", {"trust": {"sylvia": 2}, "activity_day": {"sylvia": 3}})
	var saved: Dictionary = maidens.call("save_data")
	check(int((saved.get("activity_day", {}) as Dictionary).get("sylvia", -1)) == 3,
		"save: save_data содержит activity_day sylvia == 3")
	check(int((saved.get("trust", {}) as Dictionary).get("sylvia", -1)) == 2,
		"save: save_data содержит trust sylvia == 2")
	var bucket := {}
	Events.save_collect.emit(bucket)
	check(bucket.has("forest_maidens"), "save: save_collect кладёт forest_maidens в бакет")
	maidens.call("load_data", {})
	check(maidens.call("get_trust", "sylvia") == 0,
		"save: load_data({}) сбрасывает доверие (контроль)")
	check((maidens.call("save_data") as Dictionary).get("activity_day", {}) == {},
		"save: load_data({}) сбрасывает activity_day (контроль)")
	Events.load_apply.emit(bucket)
	check(maidens.call("get_trust", "sylvia") == 2,
		"save: load_apply возвращает доверие 2")
	check(int(((maidens.call("save_data") as Dictionary).get("activity_day", {}) as Dictionary).get("sylvia", -1)) == 3,
		"save: load_apply возвращает activity_day 3")
	# Память (offended_day, chat, pending) живёт в ai_memory.json и
	# переживает load_data через _memory.load_memory().
	check(int(mem.call("get_offended_day", "sylvia")) == 3,
		"save: offended_day 3 пережил save/load")
	var reloaded_chat: Array = mem.call("get_chat", "sylvia")
	var has_marker := false
	for e_var: Variant in reloaded_chat:
		if String((e_var as Dictionary).get("text", "")) == "маркер-дом-123":
			has_marker = true
	check(has_marker, "save: реплика чата пережила save/load")
	var reloaded_sugg: Dictionary = mem.call("get_pending_suggestion", "sylvia")
	check(String(reloaded_sugg.get("kind", "")) == "rest",
		"save: pending_suggestion пережил save/load")
	# Полный цикл через диск (память НЕ чистим перед load_game: offended_day
	# и pending живут в ai_memory.json и должны переживать загрузку).
	check(main.save_game(), "save: save_game() на диск — ok")
	maidens.call("load_data", {})
	check(main.load_game(), "save: load_game() с диска — ok")
	check(maidens.call("get_trust", "sylvia") == 2,
		"save: после load_game() доверие 2")
	check(int(mem.call("get_offended_day", "sylvia")) == 3,
		"save: после load_game() offended_day 3 (из ai_memory.json)")
	check(String((mem.call("get_pending_suggestion", "sylvia") as Dictionary).get("kind", "")) == "rest",
		"save: после load_game() pending_suggestion на месте (из ai_memory.json)")
	await _wait_sec(0.8)

	# ---------- 12. уборка ----------
	mem.call("set_offended_day", "sylvia", 0)
	mem.call("clear_pending_suggestion", "sylvia")
	mem.call("save_memory")
	hud.call("close_panels", true)
	_delete_test_files()
	check(not FileAccess.file_exists(MEMORY_PATH) and not FileAccess.file_exists(LLM_CONFIG_PATH),
		"homes cleanup: тестовые ai_memory.json / ai_llm_config.json удалены в конце пробы")
