class_name ExpandedQuestsData
extends RefCounted
## Реестр расширенных квестов: продолжение сюжета (story_11..16),
## 12 квестов профессий (job_*), 6 легенд рас (leg_*) и 26 побочных (sq_*).
## Сценарий Gemini, части 1–3 (2026-12-08). Таблица ПЕРЕПИСАНА в живой формат
## StoryQuestSystem (адаптер, а не костыль-переводчик в рантайме):
##   шаг = {conditions: [...], turn_in_npc, turn_in}, условие — словарь
##   {kind: item|kill|talk}; награда = {gold, xp, guild_points, items: {id: n}}.
## Правило группировки шагов Gemini (плоский список строк) в живые шаги:
##   kill/item копятся в один шаг; talk:X закрывает накопленный шаг —
##   если в нём есть предметы с consume, talk:X и есть сдача (turn_in у X);
##   иначе накопленный шаг закрывается сам, а talk:X — отдельный шаг.
##   Последний шаг квеста всегда talk — как в story_01..10.
## description у story_11..16 — текст intro Gemini; у sq/job/leg — механика
## из целей квеста (не выдумано). intro/turn_in для sq/job/leg в ответах
## Gemini не приведены (см. scenario_part3_verification.md п.3) — диалогов
## у этих квестов нет, выдача идёт сразу с описанием (как story_04..10).
## intro/turn_in story_11..16 продублированы здесь как источник для
## DIALOGUES в StoryQuestSystem.

const NEW_NPC_SPAWNS: Dictionary = {
	"mira": {"zone": "stoneford_inn_interior", "cell": Vector2i(12, 2), "outdoor_zone": "stoneford_village", "outdoor_cell": Vector2i(25, 22)},
	"torin": {"zone": "stoneford_forge_interior", "cell": Vector2i(13, 6), "outdoor_zone": "stoneford_village", "outdoor_cell": Vector2i(62, 21)},
	"elara": {"zone": "stoneford_herb_house", "cell": Vector2i(12, 6), "outdoor_zone": "stoneford_village", "outdoor_cell": Vector2i(32, 53)},
	"kain": {"zone": "stoneford_village", "cell": Vector2i(43, 33), "indoor_zone": "stoneford_inn_interior", "indoor_cell": Vector2i(6, 8)},
	"garrick": {"zone": "east_ashlands", "cell": Vector2i(14, 33), "unlock_after": "story_10"},
	"lyra": {"zone": "east_spire", "cell": Vector2i(48, 35), "unlock_after": "story_10"},
	"veyra": {"zone": "east_sanctum", "cell": Vector2i(48, 33), "unlock_after": "story_10"},
}

## Формат записи: id, category (story|job|legend|side), title, rank, giver,
## description, steps (живой формат), reward (живой формат).
const QUESTS: Array[Dictionary] = [
	# --- СЮЖЕТ: АКТ II–III (story_11..story_16, ранг S) ---
	{
		"id": "story_11", "category": "story", "title": "Дым над Выжженным кряжем", "rank": "S", "giver": "edward",
		"description": "Разлом затянулся, Антонио, но дозорные видели сигнальный дым за перевалом. Пройди на Выжженный кряж и узнай, кто подаёт знак.",
		"steps": [{"conditions": [{"kind": "talk", "npc": "garrick"}], "turn_in_npc": "garrick", "turn_in": false}, {"conditions": [{"kind": "kill", "monster": "gloam_stalker", "count": 5}, {"kind": "item", "item": "ore", "count": 4, "consume": true}, {"kind": "item", "item": "crystal", "count": 3, "consume": true}], "turn_in_npc": "garrick", "turn_in": true}],
		"reward": {"gold": 1800, "xp": 1200, "guild_points": 400, "items": {"elixir_abyss": 1}},
		"intro": "Разлом затянулся, Антонио, но дозорные видели сигнальный дым за перевалом. Пройди на Выжженный кряж и узнай, кто подаёт знак.",
		"turn_in": "Хар-ха! Так ты и есть тот парень из Осколья?! Я Гаррик. Проход чист — беги в Кристальные шпили к учёной Лире!",
	},
	{
		"id": "story_12", "category": "story", "title": "Замолкшие шпили", "rank": "S", "giver": "garrick",
		"description": "Без пульса Печати големы в Шпилях обезумели, а Лира от камней не отходит. Помоги ей успокоить этих каменных увальней.",
		"steps": [{"conditions": [{"kind": "talk", "npc": "lyra"}], "turn_in_npc": "lyra", "turn_in": false}, {"conditions": [{"kind": "kill", "monster": "crystal_golem", "count": 4}, {"kind": "item", "item": "golem_core", "count": 2, "consume": true}, {"kind": "item", "item": "gold_ore", "count": 3, "consume": true}], "turn_in_npc": "lyra", "turn_in": true}],
		"reward": {"gold": 2200, "xp": 1500, "guild_points": 500, "items": {"upgrade_armor_golem": 1}},
		"intro": "Без пульса Печати големы в Шпилях обезумели, а Лира от камней не отходит. Помоги ей успокоить этих каменных увальней.",
		"turn_in": "Ты знаешь мою сестру Аурелию?! Она жива?! Спасибо, Антонио… Проход к Краю Печати открыт — там тебя ждёт Архивариус Вейра.",
	},
	{
		"id": "story_13", "category": "story", "title": "Архив Четырёх Корней", "rank": "S", "giver": "lyra",
		"description": "Принеси Вейре в Край Печати чистых кристаллов и глубинного золота, чтобы зажечь чаши Архива и прочесть скрижали.",
		"steps": [{"conditions": [{"kind": "talk", "npc": "veyra"}], "turn_in_npc": "veyra", "turn_in": false}, {"conditions": [{"kind": "item", "item": "crystal", "count": 6, "consume": true}, {"kind": "item", "item": "gold_ore", "count": 4, "consume": true}], "turn_in_npc": "veyra", "turn_in": true}],
		"reward": {"gold": 2600, "xp": 1800, "guild_points": 600, "items": {"upgrade_blade_abyss": 1}},
		"intro": "Принеси Вейре в Край Печати чистых кристаллов и глубинного золота, чтобы зажечь чаши Архива и прочесть скрижали.",
		"turn_in": "Ты похож на Марко. Печать была плотиной, пока народы снова не научатся беречь границу вместе. Последняя запись твоего отца: «Пусть сын не носит чужой груз один».",
	},
	{
		"id": "story_14", "category": "story", "title": "Совет Четырёх Корней", "rank": "S", "giver": "veyra",
		"description": "Обойди долину — от Тихой дубравы до Каменного Брода. Спроси все народы, готовы ли они обновить Договор Четырёх Корней.",
		"steps": [{"conditions": [{"kind": "talk", "npc": "sylvia"}], "turn_in_npc": "sylvia", "turn_in": false}, {"conditions": [{"kind": "talk", "npc": "luna"}], "turn_in_npc": "luna", "turn_in": false}, {"conditions": [{"kind": "talk", "npc": "aurelia"}], "turn_in_npc": "aurelia", "turn_in": false}, {"conditions": [{"kind": "talk", "npc": "torin"}], "turn_in_npc": "torin", "turn_in": false}, {"conditions": [{"kind": "talk", "npc": "elder"}], "turn_in_npc": "elder", "turn_in": false}, {"conditions": [{"kind": "talk", "npc": "veyra"}], "turn_in_npc": "veyra", "turn_in": false}],
		"reward": {"gold": 3000, "xp": 2000, "guild_points": 700, "items": {"greater_potion": 1}},
		"intro": "Обойди долину — от Тихой дубравы до Каменного Брода. Спроси все народы, готовы ли они обновить Договор Четырёх Корней.",
		"turn_in": "Дриада, волчица, мотылёк, гном и староста дали слово. Круг замкнулся — осталось очистить зал от последних стражей Разлома.",
	},
	{
		"id": "story_15", "category": "story", "title": "Последняя тень Края", "rank": "S", "giver": "veyra",
		"description": "Твоя книга заклинаний молчит, но с тобой опыт всех битв. Очисти Край Печати, Антонио — поставь точку в десятилетней зиме.",
		"steps": [{"conditions": [{"kind": "kill", "monster": "abyss_reaver", "count": 4}, {"kind": "item", "item": "reaper_essence", "count": 1, "consume": true}], "turn_in_npc": "veyra", "turn_in": true}, {"conditions": [{"kind": "talk", "npc": "edward"}], "turn_in_npc": "edward", "turn_in": false}],
		"reward": {"gold": 4500, "xp": 3000, "guild_points": 1000, "items": {"obsidian_blade": 1}},
		"intro": "Твоя книга заклинаний молчит, но с тобой опыт всех битв. Очисти Край Печати, Антонио — поставь точку в десятилетней зиме.",
		"turn_in": "Восточный тракт открыт. Я десять лет боялся смотреть тебе в глаза… но сегодня Марко гордился бы тобой.",
	},
	{
		"id": "story_16", "category": "story", "title": "Великий тракт и письмо в Златоврат", "rank": "S", "giver": "edward",
		"description": "Главная Гильдия Златоврата признала Осколье форпостом Нового Договора. Собери подписи друзей в грамоту и возвращайся.",
		"steps": [{"conditions": [{"kind": "talk", "npc": "marta"}], "turn_in_npc": "marta", "turn_in": false}, {"conditions": [{"kind": "talk", "npc": "tom"}], "turn_in_npc": "tom", "turn_in": false}, {"conditions": [{"kind": "talk", "npc": "mira"}], "turn_in_npc": "mira", "turn_in": false}, {"conditions": [{"kind": "talk", "npc": "elder"}], "turn_in_npc": "elder", "turn_in": false}, {"conditions": [{"kind": "talk", "npc": "edward"}], "turn_in_npc": "edward", "turn_in": false}],
		"reward": {"gold": 5000, "xp": 3500, "guild_points": 1500, "items": {"obsidian_plate": 1}},
		"intro": "Главная Гильдия Златоврата признала Осколье форпостом Нового Договора. Собери подписи друзей в грамоту и возвращайся.",
		"turn_in": "Грамота подписана. Караваны пойдут от Златоврата до Края Печати. Спасибо за всё, Антонио — дорога в большой мир открыта.",
	},
	# --- ПРОФЕССИИ / ПРИЗВАНИЯ (12 шт., F–C) ---
	{
		"id": "job_hunter_1", "category": "job", "title": "Первый след", "rank": "F", "giver": "boris",
		"description": "Задание от Бориса. убить: теневых гончих ×3; принести: кожа ×3; принести: мясо гончей ×2; поговорить с Луной; поговорить с Борисом.",
		"steps": [{"conditions": [{"kind": "kill", "monster": "shadow_hound", "count": 3}, {"kind": "item", "item": "leather", "count": 3, "consume": true}, {"kind": "item", "item": "hound_meat", "count": 2, "consume": true}], "turn_in_npc": "luna", "turn_in": true}, {"conditions": [{"kind": "talk", "npc": "boris"}], "turn_in_npc": "boris", "turn_in": false}],
		"reward": {"gold": 90, "xp": 60, "guild_points": 65, "items": {"stew_hunter": 1}},
	},
	{
		"id": "job_hunter_2", "category": "job", "title": "Клык и тишина", "rank": "D", "giver": "luna",
		"description": "Задание от Луны. убить: теневых гончих ×6; убить: сумеречных сталкеров ×3; принести: клык гончей ×4; принести: коготь сталкера ×2; поговорить с Луной.",
		"steps": [{"conditions": [{"kind": "kill", "monster": "shadow_hound", "count": 6}, {"kind": "kill", "monster": "gloam_stalker", "count": 3}, {"kind": "item", "item": "hound_fang", "count": 4, "consume": true}, {"kind": "item", "item": "stalker_claw", "count": 2, "consume": true}], "turn_in_npc": "luna", "turn_in": true}],
		"reward": {"gold": 310, "xp": 200, "guild_points": 170, "items": {"hunter_bow": 1}},
	},
	{
		"id": "job_miner_1", "category": "job", "title": "Звон породы", "rank": "E", "giver": "tom",
		"description": "Задание от Тома. принести: камень ×8; принести: руда ×6; принести: смоляной факел ×3; поговорить с Томом.",
		"steps": [{"conditions": [{"kind": "item", "item": "stone", "count": 8, "consume": true}, {"kind": "item", "item": "ore", "count": 6, "consume": true}, {"kind": "item", "item": "torch_resin", "count": 3, "consume": true}], "turn_in_npc": "tom", "turn_in": true}],
		"reward": {"gold": 150, "xp": 95, "guild_points": 100, "items": {"lantern_miner": 1}},
	},
	{
		"id": "job_miner_2", "category": "job", "title": "Глубокий забой", "rank": "C", "giver": "torin",
		"description": "Задание от Торина. убить: жутких шахтёров ×4; принести: золотая руда ×3; принести: кристалл ×4; принести: лампа шахтёра ×2; поговорить с Торином.",
		"steps": [{"conditions": [{"kind": "kill", "monster": "dread_miner", "count": 4}, {"kind": "item", "item": "gold_ore", "count": 3, "consume": true}, {"kind": "item", "item": "crystal", "count": 4, "consume": true}, {"kind": "item", "item": "miner_lamp", "count": 2, "consume": true}], "turn_in_npc": "torin", "turn_in": true}],
		"reward": {"gold": 460, "xp": 290, "guild_points": 240, "items": {"pickaxe_steel": 1}},
	},
	{
		"id": "job_smith_1", "category": "job", "title": "Проба наковальни", "rank": "E", "giver": "oleg",
		"description": "Задание от Олега. принести: руда ×6; принести: дерево ×8; принести: клык гончей ×2; поговорить с Олегом.",
		"steps": [{"conditions": [{"kind": "item", "item": "ore", "count": 6, "consume": true}, {"kind": "item", "item": "wood", "count": 8, "consume": true}, {"kind": "item", "item": "hound_fang", "count": 2, "consume": true}], "turn_in_npc": "oleg", "turn_in": true}],
		"reward": {"gold": 165, "xp": 105, "guild_points": 105, "items": {"upgrade_blade_fang": 1}},
	},
	{
		"id": "job_smith_2", "category": "job", "title": "Клинок и панцирь", "rank": "C", "giver": "oleg",
		"description": "Задание от Олега. убить: кристальных големов ×3; принести: ядро голема ×2; принести: руда ×8; принести: золотая руда ×2; поговорить с Торином; поговорить с Олегом.",
		"steps": [{"conditions": [{"kind": "kill", "monster": "crystal_golem", "count": 3}, {"kind": "item", "item": "golem_core", "count": 2, "consume": true}, {"kind": "item", "item": "ore", "count": 8, "consume": true}, {"kind": "item", "item": "gold_ore", "count": 2, "consume": true}], "turn_in_npc": "torin", "turn_in": true}, {"conditions": [{"kind": "talk", "npc": "oleg"}], "turn_in_npc": "oleg", "turn_in": false}],
		"reward": {"gold": 480, "xp": 300, "guild_points": 250, "items": {"steel_helmet": 1}},
	},
	{
		"id": "job_alch_1", "category": "job", "title": "Котёл без дыма", "rank": "F", "giver": "anna",
		"description": "Задание от Анны. принести: целебная трава ×8; принести: ягоды ×6; принести: зелье лечения ×2; поговорить с Анной.",
		"steps": [{"conditions": [{"kind": "item", "item": "herb", "count": 8, "consume": true}, {"kind": "item", "item": "berry", "count": 6, "consume": true}, {"kind": "item", "item": "health_potion", "count": 2, "consume": true}], "turn_in_npc": "anna", "turn_in": true}],
		"reward": {"gold": 95, "xp": 65, "guild_points": 70, "items": {"sickle": 1}},
	},
	{
		"id": "job_alch_2", "category": "job", "title": "Свет в реторте", "rank": "D", "giver": "elara",
		"description": "Задание от Элары. принести: железа ползуна ×3; принести: кристалл ×3; принести: целебная трава ×10; принести: эликсир глубинного зрения ×1; поговорить с Анной; поговорить с Эларой.",
		"steps": [{"conditions": [{"kind": "item", "item": "crawler_gland", "count": 3, "consume": true}, {"kind": "item", "item": "crystal", "count": 3, "consume": true}, {"kind": "item", "item": "herb", "count": 10, "consume": true}, {"kind": "item", "item": "elixir_deepsight", "count": 1, "consume": true}], "turn_in_npc": "anna", "turn_in": true}, {"conditions": [{"kind": "talk", "npc": "elara"}], "turn_in_npc": "elara", "turn_in": false}],
		"reward": {"gold": 330, "xp": 210, "guild_points": 180, "items": {"potion_hp_greater": 1}},
	},
	{
		"id": "job_keeper_1", "category": "job", "title": "Память тетради", "rank": "E", "giver": "elder",
		"description": "Задание от Фёдора. принести: кристалл ×2; принести: смоляной факел ×2; поговорить с Сильвией; поговорить с Фёдором.",
		"steps": [{"conditions": [{"kind": "item", "item": "crystal", "count": 2, "consume": true}, {"kind": "item", "item": "torch_resin", "count": 2, "consume": true}], "turn_in_npc": "sylvia", "turn_in": true}, {"conditions": [{"kind": "talk", "npc": "elder"}], "turn_in_npc": "elder", "turn_in": false}],
		"reward": {"gold": 160, "xp": 100, "guild_points": 110, "items": {"greater_potion": 1}},
	},
	{
		"id": "job_keeper_2", "category": "job", "title": "Равновесие сумерек", "rank": "C", "giver": "aurelia",
		"description": "Задание от Аурелии. убить: сумеречных сталкеров ×5; принести: кристалл ×5; принести: лампа шахтёра ×1; поговорить с Аурелией.",
		"steps": [{"conditions": [{"kind": "kill", "monster": "gloam_stalker", "count": 5}, {"kind": "item", "item": "crystal", "count": 5, "consume": true}, {"kind": "item", "item": "miner_lamp", "count": 1, "consume": true}], "turn_in_npc": "aurelia", "turn_in": true}],
		"reward": {"gold": 450, "xp": 280, "guild_points": 240, "items": {"elixir_deepsight": 1}},
	},
	{
		"id": "job_jack_1", "category": "job", "title": "На все руки мастер", "rank": "F", "giver": "marta",
		"description": "Задание от Марты. принести: дерево ×6; принести: камень ×4; принести: ягоды ×6; принести: кожа ×2; поговорить с Мартой.",
		"steps": [{"conditions": [{"kind": "item", "item": "wood", "count": 6, "consume": true}, {"kind": "item", "item": "stone", "count": 4, "consume": true}, {"kind": "item", "item": "berry", "count": 6, "consume": true}, {"kind": "item", "item": "leather", "count": 2, "consume": true}], "turn_in_npc": "marta", "turn_in": true}],
		"reward": {"gold": 110, "xp": 65, "guild_points": 75, "items": {}},
	},
	{
		"id": "job_jack_2", "category": "job", "title": "Караванная смекалка", "rank": "D", "giver": "mira",
		"description": "Задание от Миры. поговорить с Мартой; принести: руда ×5; принести: целебная трава ×6; принести: мясо гончей ×4; поговорить с Мирой.",
		"steps": [{"conditions": [{"kind": "talk", "npc": "marta"}], "turn_in_npc": "marta", "turn_in": false}, {"conditions": [{"kind": "item", "item": "ore", "count": 5, "consume": true}, {"kind": "item", "item": "herb", "count": 6, "consume": true}, {"kind": "item", "item": "hound_meat", "count": 4, "consume": true}], "turn_in_npc": "mira", "turn_in": true}],
		"reward": {"gold": 360, "xp": 215, "guild_points": 190, "items": {"battle_elixir": 1}},
	},
	# --- ЛЕГЕНДЫ РАС И БАЙКИ (6 шт., F–C) ---
	{
		"id": "leg_cabbage_war", "category": "legend", "title": "Эхо Великого Капустного Похода", "rank": "F", "giver": "mira",
		"description": "Задание от Миры. поговорить с Каином; убить: пепельных ползунов ×3; принести: ягоды ×5; принести: дерево ×6; поговорить с Мирой.",
		"steps": [{"conditions": [{"kind": "talk", "npc": "kain"}], "turn_in_npc": "kain", "turn_in": false}, {"conditions": [{"kind": "kill", "monster": "ash_crawler", "count": 3}, {"kind": "item", "item": "berry", "count": 5, "consume": true}, {"kind": "item", "item": "wood", "count": 6, "consume": true}], "turn_in_npc": "mira", "turn_in": true}],
		"reward": {"gold": 145, "xp": 90, "guild_points": 95, "items": {"stew_hunter": 1}},
	},
	{
		"id": "leg_four_roots", "category": "legend", "title": "Песнь Четырёх Корней", "rank": "E", "giver": "sylvia",
		"description": "Задание от Сильвии. принести: целебная трава ×8; принести: дерево ×6; поговорить с Эларой; поговорить с Сильвией.",
		"steps": [{"conditions": [{"kind": "item", "item": "herb", "count": 8, "consume": true}, {"kind": "item", "item": "wood", "count": 6, "consume": true}], "turn_in_npc": "elara", "turn_in": true}, {"conditions": [{"kind": "talk", "npc": "sylvia"}], "turn_in_npc": "sylvia", "turn_in": false}],
		"reward": {"gold": 195, "xp": 120, "guild_points": 125, "items": {"potion_hp_greater": 1}},
	},
	{
		"id": "leg_white_pack", "category": "legend", "title": "Клятва Белой Стаи", "rank": "D", "giver": "luna",
		"description": "Задание от Луны. убить: теневых гончих ×6; принести: клык гончей ×4; поговорить с Фёдором; поговорить с Луной.",
		"steps": [{"conditions": [{"kind": "kill", "monster": "shadow_hound", "count": 6}, {"kind": "item", "item": "hound_fang", "count": 4, "consume": true}], "turn_in_npc": "elder", "turn_in": true}, {"conditions": [{"kind": "talk", "npc": "luna"}], "turn_in_npc": "luna", "turn_in": false}],
		"reward": {"gold": 300, "xp": 190, "guild_points": 170, "items": {"upgrade_handle": 1}},
	},
	{
		"id": "leg_moth_lantern", "category": "legend", "title": "Неугасимый фонарь сумерек", "rank": "D", "giver": "aurelia",
		"description": "Задание от Аурелии. принести: кристалл ×4; принести: смоляной факел ×4; убить: сумеречных сталкеров ×4; поговорить с Аурелией.",
		"steps": [{"conditions": [{"kind": "item", "item": "crystal", "count": 4, "consume": true}, {"kind": "item", "item": "torch_resin", "count": 4, "consume": true}, {"kind": "kill", "monster": "gloam_stalker", "count": 4}], "turn_in_npc": "aurelia", "turn_in": true}],
		"reward": {"gold": 320, "xp": 205, "guild_points": 185, "items": {"lantern_miner": 1}},
	},
	{
		"id": "leg_singing_bottom", "category": "legend", "title": "Сказание о Поющем Золотом Дне", "rank": "C", "giver": "torin",
		"description": "Задание от Торина. убить: жутких шахтёров ×5; принести: золотая руда ×3; принести: кристалл ×3; поговорить с Олегом; поговорить с Торином.",
		"steps": [{"conditions": [{"kind": "kill", "monster": "dread_miner", "count": 5}, {"kind": "item", "item": "gold_ore", "count": 3, "consume": true}, {"kind": "item", "item": "crystal", "count": 3, "consume": true}], "turn_in_npc": "oleg", "turn_in": true}, {"conditions": [{"kind": "talk", "npc": "torin"}], "turn_in_npc": "torin", "turn_in": false}],
		"reward": {"gold": 470, "xp": 295, "guild_points": 245, "items": {"upgrade_armor_golem": 1}},
	},
	{
		"id": "leg_dragon_oath", "category": "legend", "title": "Печать без имени", "rank": "C", "giver": "edward",
		"description": "Задание от Эдварда. убить: кристальных големов ×4; принести: ядро голема ×2; принести: золотая руда ×2; поговорить с Фёдором; поговорить с Эдвардом.",
		"steps": [{"conditions": [{"kind": "kill", "monster": "crystal_golem", "count": 4}, {"kind": "item", "item": "golem_core", "count": 2, "consume": true}, {"kind": "item", "item": "gold_ore", "count": 2, "consume": true}], "turn_in_npc": "elder", "turn_in": true}, {"conditions": [{"kind": "talk", "npc": "edward"}], "turn_in_npc": "edward", "turn_in": false}],
		"reward": {"gold": 490, "xp": 310, "guild_points": 260, "items": {"battle_elixir": 1}},
	},
	# --- ПОБОЧНЫЕ ЗАДАНИЯ ЖИТЕЛЕЙ И ДЕВ (26 шт., F–C) ---
	{
		"id": "sq_elder_1", "category": "side", "title": "Старые межевые столбы", "rank": "F", "giver": "elder",
		"description": "Задание от Фёдора. принести: дерево ×10; принести: камень ×4; поговорить с Фёдором.",
		"steps": [{"conditions": [{"kind": "item", "item": "wood", "count": 10, "consume": true}, {"kind": "item", "item": "stone", "count": 4, "consume": true}], "turn_in_npc": "elder", "turn_in": true}],
		"reward": {"gold": 55, "xp": 35, "guild_points": 40, "items": {}},
	},
	{
		"id": "sq_elder_2", "category": "side", "title": "Огоньки памяти", "rank": "D", "giver": "elder",
		"description": "Задание от Фёдора. принести: лампа шахтёра ×2; принести: смоляной факел ×3; поговорить с Томом; поговорить с Фёдором.",
		"steps": [{"conditions": [{"kind": "item", "item": "miner_lamp", "count": 2, "consume": true}, {"kind": "item", "item": "torch_resin", "count": 3, "consume": true}], "turn_in_npc": "tom", "turn_in": true}, {"conditions": [{"kind": "talk", "npc": "elder"}], "turn_in_npc": "elder", "turn_in": false}],
		"reward": {"gold": 240, "xp": 150, "guild_points": 120, "items": {"lantern_miner": 1}},
	},
	{
		"id": "sq_edward_1", "category": "side", "title": "Потерянный устав", "rank": "E", "giver": "edward",
		"description": "Задание от Эдварда. убить: теневых гончих ×5; принести: кожа ×4; поговорить с Эдвардом.",
		"steps": [{"conditions": [{"kind": "kill", "monster": "shadow_hound", "count": 5}, {"kind": "item", "item": "leather", "count": 4, "consume": true}], "turn_in_npc": "edward", "turn_in": true}],
		"reward": {"gold": 130, "xp": 80, "guild_points": 90, "items": {}},
	},
	{
		"id": "sq_edward_2", "category": "side", "title": "Зачистка для обоза", "rank": "C", "giver": "edward",
		"description": "Задание от Эдварда. убить: кристальных големов ×3; убить: сумеречных сталкеров ×4; поговорить с Эдвардом.",
		"steps": [{"conditions": [{"kind": "kill", "monster": "crystal_golem", "count": 3}, {"kind": "kill", "monster": "gloam_stalker", "count": 4}], "turn_in_npc": "", "turn_in": false}, {"conditions": [{"kind": "talk", "npc": "edward"}], "turn_in_npc": "edward", "turn_in": false}],
		"reward": {"gold": 420, "xp": 260, "guild_points": 220, "items": {"battle_elixir": 1}},
	},
	{
		"id": "sq_marta_1", "category": "side", "title": "Секрет ягодного пирога", "rank": "F", "giver": "marta",
		"description": "Задание от Марты. принести: ягоды ×10; принести: целебная трава ×4; поговорить с Мартой.",
		"steps": [{"conditions": [{"kind": "item", "item": "berry", "count": 10, "consume": true}, {"kind": "item", "item": "herb", "count": 4, "consume": true}], "turn_in_npc": "marta", "turn_in": true}],
		"reward": {"gold": 60, "xp": 35, "guild_points": 45, "items": {"health_potion": 1}},
	},
	{
		"id": "sq_marta_2", "category": "side", "title": "Заказ на пепельную руду", "rank": "E", "giver": "marta",
		"description": "Задание от Марты. принести: руда ×6; принести: камень ×6; поговорить с Мартой.",
		"steps": [{"conditions": [{"kind": "item", "item": "ore", "count": 6, "consume": true}, {"kind": "item", "item": "stone", "count": 6, "consume": true}], "turn_in_npc": "marta", "turn_in": true}],
		"reward": {"gold": 150, "xp": 90, "guild_points": 100, "items": {}},
	},
	{
		"id": "sq_marta_3", "category": "side", "title": "Война цен с Каменным Бродом", "rank": "C", "giver": "marta",
		"description": "Задание от Марты. поговорить с Мирой; принести: кристалл ×3; принести: кожа ×5; поговорить с Мартой.",
		"steps": [{"conditions": [{"kind": "talk", "npc": "mira"}], "turn_in_npc": "mira", "turn_in": false}, {"conditions": [{"kind": "item", "item": "crystal", "count": 3, "consume": true}, {"kind": "item", "item": "leather", "count": 5, "consume": true}], "turn_in_npc": "marta", "turn_in": true}],
		"reward": {"gold": 380, "xp": 220, "guild_points": 200, "items": {"greater_potion": 1}},
	},
	{
		"id": "sq_tom_1", "category": "side", "title": "Крыша не ждёт дождя", "rank": "F", "giver": "tom",
		"description": "Задание от Тома. принести: дерево ×12; принести: смоляной факел ×2; поговорить с Томом.",
		"steps": [{"conditions": [{"kind": "item", "item": "wood", "count": 12, "consume": true}, {"kind": "item", "item": "torch_resin", "count": 2, "consume": true}], "turn_in_npc": "tom", "turn_in": true}],
		"reward": {"gold": 70, "xp": 40, "guild_points": 50, "items": {}},
	},
	{
		"id": "sq_tom_2", "category": "side", "title": "Рукоять из старого дуба", "rank": "D", "giver": "tom",
		"description": "Задание от Тома. принести: дерево ×10; принести: кожа ×4; принести: коготь сталкера ×2; поговорить с Томом.",
		"steps": [{"conditions": [{"kind": "item", "item": "wood", "count": 10, "consume": true}, {"kind": "item", "item": "leather", "count": 4, "consume": true}, {"kind": "item", "item": "stalker_claw", "count": 2, "consume": true}], "turn_in_npc": "tom", "turn_in": true}],
		"reward": {"gold": 260, "xp": 160, "guild_points": 140, "items": {"upgrade_handle": 1}},
	},
	{
		"id": "sq_anna_1", "category": "side", "title": "Утренний сбор", "rank": "F", "giver": "anna",
		"description": "Задание от Анны. принести: целебная трава ×8; принести: ягоды ×6; поговорить с Анной.",
		"steps": [{"conditions": [{"kind": "item", "item": "herb", "count": 8, "consume": true}, {"kind": "item", "item": "berry", "count": 6, "consume": true}], "turn_in_npc": "anna", "turn_in": true}],
		"reward": {"gold": 65, "xp": 40, "guild_points": 45, "items": {"health_potion": 1}},
	},
	{
		"id": "sq_anna_2", "category": "side", "title": "Лекарство от пепельного кашля", "rank": "D", "giver": "anna",
		"description": "Задание от Анны. убить: пепельных ползунов ×4; принести: железа ползуна ×3; принести: целебная трава ×6; поговорить с Анной.",
		"steps": [{"conditions": [{"kind": "kill", "monster": "ash_crawler", "count": 4}, {"kind": "item", "item": "crawler_gland", "count": 3, "consume": true}, {"kind": "item", "item": "herb", "count": 6, "consume": true}], "turn_in_npc": "anna", "turn_in": true}],
		"reward": {"gold": 250, "xp": 155, "guild_points": 130, "items": {"potion_hp_greater": 1}},
	},
	{
		"id": "sq_oleg_1", "category": "side", "title": "Дело кузнечной чести", "rank": "E", "giver": "oleg",
		"description": "Задание от Олега. принести: руда ×8; принести: камень ×6; поговорить с Торином; поговорить с Олегом.",
		"steps": [{"conditions": [{"kind": "item", "item": "ore", "count": 8, "consume": true}, {"kind": "item", "item": "stone", "count": 6, "consume": true}], "turn_in_npc": "torin", "turn_in": true}, {"conditions": [{"kind": "talk", "npc": "oleg"}], "turn_in_npc": "oleg", "turn_in": false}],
		"reward": {"gold": 170, "xp": 105, "guild_points": 110, "items": {"upgrade_blade_fang": 1}},
	},
	{
		"id": "sq_oleg_2", "category": "side", "title": "Сердце каменного щита", "rank": "C", "giver": "oleg",
		"description": "Задание от Олега. принести: ядро голема ×2; принести: руда ×6; принести: кристалл ×3; поговорить с Олегом.",
		"steps": [{"conditions": [{"kind": "item", "item": "golem_core", "count": 2, "consume": true}, {"kind": "item", "item": "ore", "count": 6, "consume": true}, {"kind": "item", "item": "crystal", "count": 3, "consume": true}], "turn_in_npc": "oleg", "turn_in": true}],
		"reward": {"gold": 410, "xp": 250, "guild_points": 210, "items": {"upgrade_armor_golem": 1}},
	},
	{
		"id": "sq_boris_1", "category": "side", "title": "Чудище у тыквенной грядки", "rank": "F", "giver": "boris",
		"description": "Задание от Бориса. убить: теневых гончих ×3; принести: клык гончей ×2; поговорить с Борисом.",
		"steps": [{"conditions": [{"kind": "kill", "monster": "shadow_hound", "count": 3}, {"kind": "item", "item": "hound_fang", "count": 2, "consume": true}], "turn_in_npc": "boris", "turn_in": true}],
		"reward": {"gold": 75, "xp": 45, "guild_points": 55, "items": {}},
	},
	{
		"id": "sq_boris_2", "category": "side", "title": "Сапоги для караула", "rank": "E", "giver": "boris",
		"description": "Задание от Бориса. принести: кожа ×6; принести: мясо гончей ×3; поговорить с Борисом.",
		"steps": [{"conditions": [{"kind": "item", "item": "leather", "count": 6, "consume": true}, {"kind": "item", "item": "hound_meat", "count": 3, "consume": true}], "turn_in_npc": "boris", "turn_in": true}],
		"reward": {"gold": 140, "xp": 85, "guild_points": 95, "items": {"stew_hunter": 1}},
	},
	{
		"id": "sq_sylvia_1", "category": "side", "title": "Шёпот старого дуба", "rank": "F", "giver": "sylvia",
		"description": "Задание от Сильвии. принести: ягоды ×6; принести: целебная трава ×6; принести: дерево ×4; поговорить с Сильвией.",
		"steps": [{"conditions": [{"kind": "item", "item": "berry", "count": 6, "consume": true}, {"kind": "item", "item": "herb", "count": 6, "consume": true}, {"kind": "item", "item": "wood", "count": 4, "consume": true}], "turn_in_npc": "sylvia", "turn_in": true}],
		"reward": {"gold": 80, "xp": 50, "guild_points": 60, "items": {"health_potion": 1}},
	},
	{
		"id": "sq_sylvia_2", "category": "side", "title": "Весточка сестре", "rank": "E", "giver": "sylvia",
		"description": "Задание от Сильвии. поговорить с Эларой; принести: целебная трава ×5; поговорить с Сильвией.",
		"steps": [{"conditions": [{"kind": "talk", "npc": "elara"}], "turn_in_npc": "elara", "turn_in": false}, {"conditions": [{"kind": "item", "item": "herb", "count": 5, "consume": true}], "turn_in_npc": "sylvia", "turn_in": true}],
		"reward": {"gold": 160, "xp": 100, "guild_points": 110, "items": {"elixir_deepsight": 1}},
	},
	{
		"id": "sq_luna_1", "category": "side", "title": "Спор на лучший ужин", "rank": "E", "giver": "luna",
		"description": "Задание от Луны. принести: мясо гончей ×4; принести: ягоды ×4; поговорить с Анной; поговорить с Луной.",
		"steps": [{"conditions": [{"kind": "item", "item": "hound_meat", "count": 4, "consume": true}, {"kind": "item", "item": "berry", "count": 4, "consume": true}], "turn_in_npc": "anna", "turn_in": true}, {"conditions": [{"kind": "talk", "npc": "luna"}], "turn_in_npc": "luna", "turn_in": false}],
		"reward": {"gold": 175, "xp": 110, "guild_points": 115, "items": {"stew_hunter": 1}},
	},
	{
		"id": "sq_luna_2", "category": "side", "title": "След белой стаи", "rank": "D", "giver": "luna",
		"description": "Задание от Луны. убить: теневых гончих ×6; принести: клык гончей ×4; принести: кожа ×4; поговорить с Луной.",
		"steps": [{"conditions": [{"kind": "kill", "monster": "shadow_hound", "count": 6}, {"kind": "item", "item": "hound_fang", "count": 4, "consume": true}, {"kind": "item", "item": "leather", "count": 4, "consume": true}], "turn_in_npc": "luna", "turn_in": true}],
		"reward": {"gold": 280, "xp": 175, "guild_points": 160, "items": {"battle_elixir": 1}},
	},
	{
		"id": "sq_aurelia_1", "category": "side", "title": "Фонари для заблудившихся", "rank": "D", "giver": "aurelia",
		"description": "Задание от Аурелии. принести: смоляной факел ×4; принести: кристалл ×3; убить: сумеречных сталкеров ×4; поговорить с Аурелией.",
		"steps": [{"conditions": [{"kind": "item", "item": "torch_resin", "count": 4, "consume": true}, {"kind": "item", "item": "crystal", "count": 3, "consume": true}, {"kind": "kill", "monster": "gloam_stalker", "count": 4}], "turn_in_npc": "aurelia", "turn_in": true}],
		"reward": {"gold": 300, "xp": 190, "guild_points": 175, "items": {"lantern_miner": 1}},
	},
	{
		"id": "sq_aurelia_2", "category": "side", "title": "Стеклянная песня", "rank": "C", "giver": "aurelia",
		"description": "Задание от Аурелии. принести: кристалл ×6; принести: коготь сталкера ×3; поговорить с Аурелией.",
		"steps": [{"conditions": [{"kind": "item", "item": "crystal", "count": 6, "consume": true}, {"kind": "item", "item": "stalker_claw", "count": 3, "consume": true}], "turn_in_npc": "aurelia", "turn_in": true}],
		"reward": {"gold": 440, "xp": 270, "guild_points": 230, "items": {"elixir_deepsight": 1}},
	},
	{
		"id": "sq_mira_1", "category": "side", "title": "Таверна без мяса — не таверна!", "rank": "E", "giver": "mira",
		"description": "Задание от Миры. принести: мясо гончей ×5; принести: ягоды ×6; принести: целебная трава ×4; поговорить с Мирой.",
		"steps": [{"conditions": [{"kind": "item", "item": "hound_meat", "count": 5, "consume": true}, {"kind": "item", "item": "berry", "count": 6, "consume": true}, {"kind": "item", "item": "herb", "count": 4, "consume": true}], "turn_in_npc": "mira", "turn_in": true}],
		"reward": {"gold": 165, "xp": 100, "guild_points": 110, "items": {"stew_hunter": 1}},
	},
	{
		"id": "sq_torin_1", "category": "side", "title": "Камень из ущелья", "rank": "D", "giver": "torin",
		"description": "Задание от Торина. убить: пепельных ползунов ×5; принести: камень ×8; принести: руда ×6; поговорить с Торином.",
		"steps": [{"conditions": [{"kind": "kill", "monster": "ash_crawler", "count": 5}, {"kind": "item", "item": "stone", "count": 8, "consume": true}, {"kind": "item", "item": "ore", "count": 6, "consume": true}], "turn_in_npc": "torin", "turn_in": true}],
		"reward": {"gold": 290, "xp": 180, "guild_points": 165, "items": {"pickaxe_iron": 1}},
	},
	{
		"id": "sq_elara_1", "category": "side", "title": "Сбежавшая настойка", "rank": "E", "giver": "elara",
		"description": "Задание от Элары. принести: целебная трава ×8; принести: кристалл ×2; принести: ягодное желе ×1; поговорить с Эларой.",
		"steps": [{"conditions": [{"kind": "item", "item": "herb", "count": 8, "consume": true}, {"kind": "item", "item": "crystal", "count": 2, "consume": true}, {"kind": "item", "item": "jelly_crawler", "count": 1, "consume": true}], "turn_in_npc": "elara", "turn_in": true}],
		"reward": {"gold": 185, "xp": 115, "guild_points": 120, "items": {"greater_potion": 1}},
	},
	{
		"id": "sq_kain_1", "category": "side", "title": "Стратегический подвиг", "rank": "F", "giver": "kain",
		"description": "Задание от Каина. убить: теневых гончих ×3; принести: клык гончей ×2; поговорить с Каином.",
		"steps": [{"conditions": [{"kind": "kill", "monster": "shadow_hound", "count": 3}, {"kind": "item", "item": "hound_fang", "count": 2, "consume": true}], "turn_in_npc": "kain", "turn_in": true}],
		"reward": {"gold": 85, "xp": 55, "guild_points": 65, "items": {}},
	},
	{
		"id": "sq_kain_2", "category": "side", "title": "Свободу посудомойщику!", "rank": "C", "giver": "kain",
		"description": "Задание от Каина. принести: руда ×5; принести: кристалл ×3; поговорить с Мирой; поговорить с Каином.",
		"steps": [{"conditions": [{"kind": "item", "item": "ore", "count": 5, "consume": true}, {"kind": "item", "item": "crystal", "count": 3, "consume": true}], "turn_in_npc": "mira", "turn_in": true}, {"conditions": [{"kind": "talk", "npc": "kain"}], "turn_in_npc": "kain", "turn_in": false}],
		"reward": {"gold": 360, "xp": 220, "guild_points": 195, "items": {"lockpick_stalker": 1}},
	},
]

static func get_by_id(quest_id: String) -> Dictionary:
	for q in QUESTS:
		if q["id"] == quest_id:
			return q
	return {}

static func get_for_giver(npc_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for q in QUESTS:
		if q["giver"] == npc_id:
			out.append(q)
	return out

## Сюжетные квесты (story_11..16) — для линейной цепочки StoryQuests.
static func get_story_quests() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for q in QUESTS:
		if q["category"] == "story":
			out.append(q)
	return out

## Параллельные квесты (job/legend/side) — выдаются дателями при разговоре.
static func get_side_quests() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for q in QUESTS:
		if q["category"] != "story":
			out.append(q)
	return out

