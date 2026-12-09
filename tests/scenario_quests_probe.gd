extends Node
## Проба квестов сценария (2026-12-08): 50 квестов ExpandedQuestsData
## в живом формате StoryQuestSystem: уникальные id, живые шаги/награды,
## гейт story_11 после story_10, side по рангу, сейв/загрузка side,
## только одно активное задание, диалоги story_11..16.
## Запуск: godot --headless --path . res://tests/scenario_quests_probe.tscn

var _passes := 0
var _failures: Array[String] = []


func check(cond: bool, test_name: String) -> void:
	if cond:
		_passes += 1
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


const MONSTERS := ["shadow_hound", "ash_crawler", "gloam_stalker", "crystal_golem", "dread_miner", "abyss_reaver"]
const NPCS := ["marta", "tom", "anna", "oleg", "boris", "edward", "elder",
	"mira", "torin", "elara", "kain", "garrick", "lyra", "veyra",
	"sylvia", "luna", "aurelia"]
const RANKS := ["F", "E", "D", "C", "B", "A", "S"]


func _run() -> void:
	StoryQuests.reset()
	StoryQuests.set_guild_rank("F")

	var table: Array = ExpandedQuestsData.QUESTS
	check(table.size() == 50, "всего квестов 50 (факт %d)" % table.size())

	var seen: Dictionary = {}
	var cats := {"story": 0, "job": 0, "legend": 0, "side": 0}
	for q in table:
		var qid := String(q["id"])
		check(not seen.has(qid), "id уникален: %s" % qid)
		seen[qid] = true
		check(cats.has(String(q.get("category", "?"))), "категория известна: %s" % qid)
		cats[String(q.get("category", "?"))] = int(cats.get(String(q.get("category", "?")), 0)) + 1
		check(String(q.get("rank", "?")) in RANKS, "ранг валиден: %s" % qid)
		check(String(q.get("giver", "?")) in NPCS, "датель существует: %s -> %s" % [qid, String(q.get("giver", "?"))])
		check(String(q.get("title", "")) != "", "заголовок непустой: %s" % qid)
		check(String(q.get("description", "")) != "", "описание непустое: %s" % qid)

		# Живой формат шага: условия-словари. turn_in_npc в СЫРОЙ таблице
		# может быть "" (авто-шаг) — нормализация при загрузке подставляет
		# giver (проверяется ниже на системной копии).
		var steps: Array = q["steps"]
		check(not steps.is_empty(), "шаги непустые: %s" % qid)
		for st in steps:
			check((st["conditions"] as Array).size() > 0, "условия шага непустые: %s" % qid)
			check(typeof(st.get("turn_in", false)) == TYPE_BOOL, "turn_in bool: %s" % qid)
			for c in (st["conditions"] as Array):
				var kind := String(c.get("kind", "?"))
				check(kind in ["item", "kill", "talk"], "kind условия: %s %s" % [qid, kind])
				if kind == "item":
					check(not Inventory.get_item_info(String(c.get("item", ""))).is_empty(), "предмет шага существует: %s %s" % [qid, String(c.get("item", ""))])
					check(int(c.get("count", 0)) > 0, "count предмета > 0: %s" % qid)
				elif kind == "kill":
					check(String(c.get("monster", "")) in MONSTERS, "монстр шага из 6 видов: %s %s" % [qid, String(c.get("monster", ""))])
					check(int(c.get("count", 0)) > 0, "count убийств > 0: %s" % qid)
				elif kind == "talk":
					check(String(c.get("npc", "")) in NPCS, "NPC шага существует: %s %s" % [qid, String(c.get("npc", ""))])
		# Последний шаг — разговор или сдача (инвариант таблицы Gemini).
		var last: Dictionary = steps[steps.size() - 1]
		var last_talk := false
		for c in (last["conditions"] as Array):
			if String(c.get("kind", "")) == "talk":
				last_talk = true
		check(last_talk or bool(last.get("turn_in", false)), "последний шаг — talk/сдача: %s" % qid)

		# Живой формат награды.
		var rew: Dictionary = q["reward"]
		check(int(rew.get("gold", -1)) >= 0, "награда gold >= 0: %s" % qid)
		check(int(rew.get("xp", 0)) > 0, "награда xp > 0: %s" % qid)
		check(int(rew.get("guild_points", -1)) >= 0, "награда guild_points >= 0: %s" % qid)
		for item_id in (rew.get("items", {}) as Dictionary).keys():
			check(not Inventory.get_item_info(String(item_id)).is_empty(), "предмет награды существует: %s %s" % [qid, String(item_id)])

	check(cats["story"] == 6, "story-квестов 6 (факт %d)" % cats["story"])
	check(cats["job"] == 12, "job-квестов 12 (факт %d)" % cats["job"])
	check(cats["legend"] == 6, "legend-квестов 6 (факт %d)" % cats["legend"])
	check(cats["side"] == 26, "side-квестов 26 (факт %d)" % cats["side"])

	# Все 50 резолвятся через единый API системы, и у всех шагов
	# системной копии turn_in_npc заполнен (нормализация _normalize_quest).
	for q in table:
		var got := StoryQuests.get_quest(String(q["id"]))
		check(not got.is_empty(), "get_quest резолвит: %s" % String(q["id"]))
		for st in (got["steps"] as Array):
			check(String(st.get("turn_in_npc", "")) != "", "turn_in_npc заполнен (система): %s" % String(q["id"]))
	check(StoryQuests.get_quest("no_such_quest").is_empty(), "get_quest неизвестного id пуст")

	# Имена NPC и предметов для новых квестов — в таблицах системы.
	for nid in ["mira", "torin", "elara", "kain", "garrick", "lyra", "veyra", "sylvia", "luna", "aurelia"]:
		check(StoryQuestSystem.NPC_NAMES.has(nid), "NPC_NAMES имеет %s" % nid)
		check(StoryQuestSystem.NPC_NAMES_WITH.has(nid), "NPC_NAMES_WITH имеет %s" % nid)
	for iid in ["torch_resin", "lantern_miner", "jelly_crawler", "stew_hunter", "pickaxe_steel", "sickle", "elixir_deepsight", "elixir_abyss", "health_potion", "greater_potion", "potion_hp_greater", "battle_elixir", "upgrade_blade_fang", "upgrade_handle", "upgrade_armor_golem", "upgrade_blade_abyss", "lockpick_stalker", "obsidian_blade", "obsidian_plate", "pickaxe_iron"]:
		check(StoryQuestSystem.ITEM_NAMES.has(iid), "ITEM_NAMES имеет %s" % iid)

	# Доступность на ранге F, свежий сейв: story_01 — да, story_02..16 — нет.
	var avail := StoryQuests.get_available_quests()
	var avail_ids: Array[String] = []
	for q in avail:
		avail_ids.append(String(q["id"]))
	check("story_01" in avail_ids, "на ранге F доступен story_01")
	for i in range(2, 17):
		check(not ("story_%02d" % i in avail_ids), "story_%02d недоступен до сдачи предыдущего" % i)
	for fid in ["job_hunter_1", "job_alch_1", "job_jack_1", "leg_cabbage_war"]:
		check(fid in avail_ids, "на ранге F доступен %s" % fid)
	check(not ("job_hunter_2" in avail_ids), "job_hunter_2 (D) недоступен на ранге F")

	# На ранге S доступны все 44 побочных, но НЕ story_11 (story_10 не сдан).
	StoryQuests.set_guild_rank("S")
	avail = StoryQuests.get_available_quests()
	avail_ids.clear()
	for q in avail:
		avail_ids.append(String(q["id"]))
	var side_count := 0
	for q in table:
		if String(q.get("category", "")) != "story" and String(q["id"]) in avail_ids:
			side_count += 1
	check(side_count == 44, "на ранге S доступны все 44 побочных (факт %d)" % side_count)
	check(not ("story_11" in avail_ids), "story_11 недоступен без сдачи story_10")

	# Гейт story_11: после сдачи story_01..10 открывается story_11, но не story_12.
	var done: Array = []
	for i in range(1, 11):
		done.append("story_%02d" % i)
	StoryQuests.load_data({"completed": done})
	avail = StoryQuests.get_available_quests()
	avail_ids.clear()
	for q in avail:
		avail_ids.append(String(q["id"]))
	check("story_11" in avail_ids, "после story_10 доступен story_11")
	check(not ("story_12" in avail_ids), "story_12 недоступен до сдачи story_11")
	check(StoryQuests.get_completed_ids().size() == 10, "completed_ids после загрузки: 10")
	StoryQuests.reset()

	# Сейв/загрузка побочных: side_completed + активный side-квест.
	var j2: Dictionary = StoryQuests.get_quest("job_hunter_2")
	var conds: Array = (j2["steps"][0] as Dictionary)["conditions"]
	var prog: Array = []
	prog.resize(conds.size())
	prog.fill(0)
	StoryQuests.load_data({"completed": [], "side_completed": ["job_hunter_1"], "active": "job_hunter_2", "step": 0, "progress": prog})
	check(StoryQuests.is_completed("job_hunter_1"), "side_completed грузится: job_hunter_1")
	check(StoryQuests.get_active_quest_id() == "job_hunter_2", "активный side-квест грузится")
	var saved := StoryQuests.save_data()
	check("job_hunter_1" in (saved.get("side_completed", []) as Array), "save_data хранит side_completed")
	check(String(saved.get("active", "")) == "job_hunter_2", "save_data хранит активный side id")
	check("job_hunter_1" in StoryQuests.get_completed_ids(), "get_completed_ids включает side")
	StoryQuests.reset()

	# Только одно активное задание: взял side — сюжетный взять нельзя.
	StoryQuests.set_guild_rank("S")
	check(StoryQuests.start_quest("job_hunter_1"), "start_quest side: true")
	check(StoryQuests.get_active_quest_id() == "job_hunter_1", "активен job_hunter_1")
	check(not StoryQuests.start_quest("story_01"), "второй квест не берётся, пока активен первый")
	check(not StoryQuests.start_quest("job_hunter_1"), "тот же квест повторно не берётся")
	StoryQuests.reset()

	# Диалоги: story_11..16 есть, у job — пусто (задокументированный пробел).
	var d11 := StoryQuests.get_dialogue("story_11", "intro")
	check(not d11.is_empty(), "story_11 intro непустой")
	check(String((d11[0] as Dictionary).get("speaker", "")) == "edward", "story_11 intro говорит edward")
	var d11t := StoryQuests.get_dialogue("story_11", "turn_in")
	check(String((d11t[0] as Dictionary).get("speaker", "")) == "garrick", "story_11 turn_in говорит garrick")
	var d16t := StoryQuests.get_dialogue("story_16", "turn_in")
	check(String((d16t[0] as Dictionary).get("speaker", "")) == "edward", "story_16 turn_in говорит edward")
	check(StoryQuests.get_dialogue("job_hunter_1", "intro").is_empty(), "job intro пуст (текстов нет)")
	check(StoryQuests.get_dialogue("sq_marta_1", "intro").is_empty(), "sq intro пуст (текстов нет)")

	# Прогресс/шаги через единый API.
	check(StoryQuests.get_progress_text("job_hunter_1") != "", "get_progress_text side непустой")
	var info := StoryQuests.get_step_info("job_hunter_1")
	check(int(info.get("step", -1)) == 0, "get_step_info: шаг 0 до старта")
	check(int(info.get("steps", 0)) >= 1, "get_step_info: шагов >= 1")
	check(StoryQuests.get_turn_in_npc("job_hunter_1") == "", "get_turn_in_npc неактивного пуст")

	StoryQuests.reset()
	StoryQuests.set_guild_rank("F")
