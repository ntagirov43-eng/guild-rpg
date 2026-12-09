extends Node
## Проба профессий сценария (2026-12-08): титулы Призваний по сданным
## job-квестам; «Хранитель Нового Договора» — только после story_16.
## Запуск: godot --headless --path . res://tests/scenario_professions_probe.tscn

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


func _run() -> void:
	check(GuildProfessionsData.PROFESSIONS.size() == 6, "призваний 6")
	check(GuildProfessionsData.get_primary_title([]) == "Новичок Осколья", "без квестов — Новичок Осколья")
	check(GuildProfessionsData.get_unlocked_titles([]).is_empty(), "без квестов — титулов нет")

	# Все id квестов в таблице профессий существуют в реестре квестов.
	for prof in GuildProfessionsData.PROFESSIONS:
		for key in ["tier1_quest", "tier2_quest"]:
			var qid := String(prof[key])
			check(not ExpandedQuestsData.get_by_id(qid).is_empty(), "квест профессии существует: %s" % qid)
			check(String(ExpandedQuestsData.get_by_id(qid).get("category", "")) == "job", "квест профессии — job: %s" % qid)
		var pg := String(prof.get("postgame_quest", ""))
		if pg != "":
			check(not ExpandedQuestsData.get_by_id(pg).is_empty(), "пост-игровой квест существует: %s" % pg)
		for mentor in (prof["mentors"] as Array):
			check(String(mentor) in ["boris", "luna", "tom", "torin", "oleg", "anna", "elara", "elder", "aurelia", "marta", "mira"],
				"наставник существует: %s" % String(mentor))

	# Ступени: tier1 → tier2 (без дублей), postgame — только после story_16.
	check(GuildProfessionsData.get_primary_title(["job_hunter_1"]) == "Ученик-следопыт", "hunter tier1")
	check(GuildProfessionsData.get_primary_title(["job_hunter_1", "job_hunter_2"]) == "Мастер-следопыт", "hunter tier2")
	check(GuildProfessionsData.get_unlocked_titles(["job_hunter_1", "job_hunter_2"]).size() == 1, "tier2 не дублирует tier1")
	check(GuildProfessionsData.get_primary_title(["job_miner_1", "job_miner_2"]) == "Мастер-рудознатец", "miner tier2")
	check(GuildProfessionsData.get_primary_title(["job_smith_1", "job_smith_2"]) == "Мастер-оружейник", "smith tier2")
	check(GuildProfessionsData.get_primary_title(["job_alch_1", "job_alch_2"]) == "Мастер-алхимик", "alch tier2")
	check(GuildProfessionsData.get_primary_title(["job_keeper_1", "job_keeper_2"]) == "Знаток Печати", "keeper tier2 без story_16")
	check(GuildProfessionsData.get_primary_title(["job_keeper_1", "job_keeper_2", "story_16"]) == "Хранитель Нового Договора", "keeper postgame после story_16")
	check(GuildProfessionsData.get_primary_title(["story_16"]) == "Хранитель Нового Договора", "story_16 один даёт пост-титул")
	check(GuildProfessionsData.get_primary_title(["story_15"]) == "Новичок Осколья", "story_15 НЕ даёт пост-титул")
	check(GuildProfessionsData.get_primary_title(["job_hunter_2", "story_16"]) == "Хранитель Нового Договора", "пост-титул главнее прочих")
	var all_t2 := ["job_hunter_2", "job_miner_2", "job_smith_2", "job_alch_2", "job_keeper_2", "job_jack_2"]
	check(GuildProfessionsData.get_unlocked_titles(all_t2).size() == 6, "все 6 профессий tier2 — 6 титулов")
	check(GuildProfessionsData.get_primary_title(["job_jack_1", "job_jack_2"]) == "Гильдейский посредник", "broker tier2")
