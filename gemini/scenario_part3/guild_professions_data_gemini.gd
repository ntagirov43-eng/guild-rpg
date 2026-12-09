## REFERENCE ONLY — ответ Gemini, часть 3 (ссылка l7O86HLfm0CY), 2026-12-08.
## Оригинал: class_name GuildProfessionsData — СНЯТО намеренно (см. npc_identity_gemini.gd).
## НЕ класть в scripts/ без сверки и решения пользователя.
extends RefCounted
## Призвания (профессии) Гильдии авантюристов и их ступени.

const PROFESSIONS: Array[Dictionary] = [
	{
		"id": "hunter",
		"name": "Следопыт-охотник",
		"mentors": ["boris", "luna"],
		"tier1_quest": "job_hunter_1",
		"tier1_title": "Ученик-следопыт",
		"tier2_quest": "job_hunter_2",
		"tier2_title": "Мастер-следопыт",
	},
	{
		"id": "miner",
		"name": "Рудознатец-проходчик",
		"mentors": ["tom", "torin"],
		"tier1_quest": "job_miner_1",
		"tier1_title": "Ученик-рудознатец",
		"tier2_quest": "job_miner_2",
		"tier2_title": "Мастер-рудознатец",
	},
	{
		"id": "smith",
		"name": "Мастер-оружейник",
		"mentors": ["oleg", "torin"],
		"tier1_quest": "job_smith_1",
		"tier1_title": "Подмастерье оружейника",
		"tier2_quest": "job_smith_2",
		"tier2_title": "Мастер-оружейник",
	},
	{
		"id": "alchemist",
		"name": "Травник-алхимик",
		"mentors": ["anna", "elara"],
		"tier1_quest": "job_alch_1",
		"tier1_title": "Ученик-алхимик",
		"tier2_quest": "job_alch_2",
		"tier2_title": "Мастер-алхимик",
	},
	{
		"id": "keeper",
		"name": "Хранитель Знаков",
		"mentors": ["elder", "aurelia"],
		"tier1_quest": "job_keeper_1",
		"tier1_title": "Послушник Печати",
		"tier2_quest": "job_keeper_2",
		"tier2_title": "Знаток Печати",
		"postgame_quest": "story_16",
		"postgame_title": "Хранитель Нового Договора",
	},
	{
		"id": "broker",
		"name": "Гильдейский посредник",
		"mentors": ["marta", "mira"],
		"tier1_quest": "job_jack_1",
		"tier1_title": "Разнорабочий Гильдии",
		"tier2_quest": "job_jack_2",
		"tier2_title": "Гильдейский посредник",
	},
]

## Возвращает массив открытых титулов игрока по списку завершённых quest_id.
static func get_unlocked_titles(completed_quests: Array) -> Array[String]:
	var result: Array[String] = []
	for prof in PROFESSIONS:
		var pg_q := String(prof.get("postgame_quest", ""))
		if pg_q != "" and pg_q in completed_quests:
			result.append(String(prof["postgame_title"]))
		elif String(prof["tier2_quest"]) in completed_quests:
			result.append(String(prof["tier2_title"]))
		elif String(prof["tier1_quest"]) in completed_quests:
			result.append(String(prof["tier1_title"]))
	return result

## Возвращает высший/актуальный титул для отображения в окне «Профиль».
static func get_primary_title(completed_quests: Array) -> String:
	var titles := get_unlocked_titles(completed_quests)
	if titles.is_empty():
		return "Новичок Осколья"
	if "Хранитель Нового Договора" in titles:
		return "Хранитель Нового Договора"
	return titles[titles.size() - 1]
