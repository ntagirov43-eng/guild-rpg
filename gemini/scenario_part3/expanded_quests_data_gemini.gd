## REFERENCE ONLY — ответ Gemini, часть 3 (ссылка l7O86HLfm0CY), 2026-12-08.
## Оригинал: class_name ExpandedQuestsData — СНЯТО намеренно (см. npc_identity_gemini.gd).
## НЕ класть в scripts/ без сверки и решения пользователя.
## ВНИМАНИЕ: тексты intro/turn_in для sq_*/job_*/leg_* в оригинале НЕ приведены
## (Gemini оставил их «на перенос из Частей I–II»); у story_11..16 — полностью.
extends RefCounted
## Реестр расширенных квестов: продолжение сюжета (story_11..16),
## 12 квестов профессий (job_*), 6 легенд рас (leg_*) и 26 побочных (sq_*).

const NEW_NPC_SPAWNS: Dictionary = {
	"mira": {"zone": "stoneford_inn_interior", "cell": Vector2i(12, 2), "outdoor_zone": "stoneford_village", "outdoor_cell": Vector2i(25, 22)},
	"torin": {"zone": "stoneford_forge_interior", "cell": Vector2i(13, 6), "outdoor_zone": "stoneford_village", "outdoor_cell": Vector2i(62, 21)},
	"elara": {"zone": "stoneford_herb_house", "cell": Vector2i(12, 6), "outdoor_zone": "stoneford_village", "outdoor_cell": Vector2i(32, 53)},
	"kain": {"zone": "stoneford_village", "cell": Vector2i(43, 33), "indoor_zone": "stoneford_inn_interior", "indoor_cell": Vector2i(6, 8)},
	"garrick": {"zone": "east_ashlands", "cell": Vector2i(14, 33), "unlock_after": "story_10"},
	"lyra": {"zone": "east_spire", "cell": Vector2i(48, 35), "unlock_after": "story_10"},
	"veyra": {"zone": "east_sanctum", "cell": Vector2i(48, 33), "unlock_after": "story_10"},
}

## Формат записи: id, category (story|job|legend|side), title, rank, giver, steps, reward, intro, turn_in.
const QUESTS: Array[Dictionary] = [
	# --- СЮЖЕТ: АКТ II–III (story_11..story_16, ранг S) ---
	{
		"id": "story_11", "category": "story", "title": "Дым над Выжженным кряжем", "rank": "S", "giver": "edward",
		"steps": ["talk:garrick", "kill:gloam_stalker:5", "ore:4", "crystal:3", "talk:garrick"],
		"reward": {"gold": 1800, "exp": 1200, "guild_points": 400, "item": "elixir_abyss"},
		"intro": "Разлом затянулся, Антонио, но дозорные видели сигнальный дым за перевалом. Пройди на Выжженный кряж и узнай, кто подаёт знак.",
		"turn_in": "Хар-ха! Так ты и есть тот парень из Осколья?! Я Гаррик. Проход чист — беги в Кристальные шпили к учёной Лире!",
	},
	{
		"id": "story_12", "category": "story", "title": "Замолкшие шпили", "rank": "S", "giver": "garrick",
		"steps": ["talk:lyra", "kill:crystal_golem:4", "golem_core:2", "gold_ore:3", "talk:lyra"],
		"reward": {"gold": 2200, "exp": 1500, "guild_points": 500, "item": "upgrade_armor_golem"},
		"intro": "Без пульса Печати големы в Шпилях обезумели, а Лира от камней не отходит. Помоги ей успокоить этих каменных увальней.",
		"turn_in": "Ты знаешь мою сестру Аурелию?! Она жива?! Спасибо, Антонио… Проход к Краю Печати открыт — там тебя ждёт Архивариус Вейра.",
	},
	{
		"id": "story_13", "category": "story", "title": "Архив Четырёх Корней", "rank": "S", "giver": "lyra",
		"steps": ["talk:veyra", "crystal:6", "gold_ore:4", "talk:veyra"],
		"reward": {"gold": 2600, "exp": 1800, "guild_points": 600, "item": "upgrade_blade_abyss"},
		"intro": "Принеси Вейре в Край Печати чистых кристаллов и глубинного золота, чтобы зажечь чаши Архива и прочесть скрижали.",
		"turn_in": "Ты похож на Марко. Печать была плотиной, пока народы снова не научатся беречь границу вместе. Последняя запись твоего отца: «Пусть сын не носит чужой груз один».",
	},
	{
		"id": "story_14", "category": "story", "title": "Совет Четырёх Корней", "rank": "S", "giver": "veyra",
		"steps": ["talk:sylvia", "talk:luna", "talk:aurelia", "talk:torin", "talk:elder", "talk:veyra"],
		"reward": {"gold": 3000, "exp": 2000, "guild_points": 700, "item": "greater_potion"},
		"intro": "Обойди долину — от Тихой дубравы до Каменного Брода. Спроси все народы, готовы ли они обновить Договор Четырёх Корней.",
		"turn_in": "Дриада, волчица, мотылёк, гном и староста дали слово. Круг замкнулся — осталось очистить зал от последних стражей Разлома.",
	},
	{
		"id": "story_15", "category": "story", "title": "Последняя тень Края", "rank": "S", "giver": "veyra",
		"steps": ["kill:abyss_reaver:4", "reaper_essence:1", "talk:veyra", "talk:edward"],
		"reward": {"gold": 4500, "exp": 3000, "guild_points": 1000, "item": "obsidian_blade"},
		"intro": "Твоя книга заклинаний молчит, но с тобой опыт всех битв. Очисти Край Печати, Антонио — поставь точку в десятилетней зиме.",
		"turn_in": "Восточный тракт открыт. Я десять лет боялся смотреть тебе в глаза… но сегодня Марко гордился бы тобой.",
	},
	{
		"id": "story_16", "category": "story", "title": "Великий тракт и письмо в Златоврат", "rank": "S", "giver": "edward",
		"steps": ["talk:marta", "talk:tom", "talk:mira", "talk:elder", "talk:edward"],
		"reward": {"gold": 5000, "exp": 3500, "guild_points": 1500, "item": "obsidian_plate"},
		"intro": "Главная Гильдия Златоврата признала Осколье форпостом Нового Договора. Собери подписи друзей в грамоту и возвращайся.",
		"turn_in": "Грамота подписана. Караваны пойдут от Златоврата до Края Печати. Спасибо за всё, Антонио — дорога в большой мир открыта.",
	},

	# --- ПРОФЕССИИ / ПРИЗВАНИЯ (12 шт., F–C) ---
	{"id": "job_hunter_1", "category": "job", "title": "Первый след", "rank": "F", "giver": "boris", "steps": ["kill:shadow_hound:3", "leather:3", "hound_meat:2", "talk:luna", "talk:boris"], "reward": {"gold": 90, "exp": 60, "guild_points": 65, "item": "stew_hunter"}},
	{"id": "job_hunter_2", "category": "job", "title": "Клык и тишина", "rank": "D", "giver": "luna", "steps": ["kill:shadow_hound:6", "kill:gloam_stalker:3", "hound_fang:4", "stalker_claw:2", "talk:luna"], "reward": {"gold": 310, "exp": 200, "guild_points": 170, "item": "hunter_bow"}},
	{"id": "job_miner_1", "category": "job", "title": "Звон породы", "rank": "E", "giver": "tom", "steps": ["stone:8", "ore:6", "torch_resin:3", "talk:tom"], "reward": {"gold": 150, "exp": 95, "guild_points": 100, "item": "lantern_miner"}},
	{"id": "job_miner_2", "category": "job", "title": "Глубокий забой", "rank": "C", "giver": "torin", "steps": ["kill:dread_miner:4", "gold_ore:3", "crystal:4", "miner_lamp:2", "talk:torin"], "reward": {"gold": 460, "exp": 290, "guild_points": 240, "item": "pickaxe_steel"}},
	{"id": "job_smith_1", "category": "job", "title": "Проба наковальни", "rank": "E", "giver": "oleg", "steps": ["ore:6", "wood:8", "hound_fang:2", "talk:oleg"], "reward": {"gold": 165, "exp": 105, "guild_points": 105, "item": "upgrade_blade_fang"}},
	{"id": "job_smith_2", "category": "job", "title": "Клинок и панцирь", "rank": "C", "giver": "oleg", "steps": ["kill:crystal_golem:3", "golem_core:2", "ore:8", "gold_ore:2", "talk:torin", "talk:oleg"], "reward": {"gold": 480, "exp": 300, "guild_points": 250, "item": "steel_helmet"}},
	{"id": "job_alch_1", "category": "job", "title": "Котёл без дыма", "rank": "F", "giver": "anna", "steps": ["herb:8", "berry:6", "health_potion:2", "talk:anna"], "reward": {"gold": 95, "exp": 65, "guild_points": 70, "item": "sickle"}},
	{"id": "job_alch_2", "category": "job", "title": "Свет в реторте", "rank": "D", "giver": "elara", "steps": ["crawler_gland:3", "crystal:3", "herb:10", "elixir_deepsight:1", "talk:anna", "talk:elara"], "reward": {"gold": 330, "exp": 210, "guild_points": 180, "item": "potion_hp_greater"}},
	{"id": "job_keeper_1", "category": "job", "title": "Память тетради", "rank": "E", "giver": "elder", "steps": ["crystal:2", "torch_resin:2", "talk:sylvia", "talk:elder"], "reward": {"gold": 160, "exp": 100, "guild_points": 110, "item": "greater_potion"}},
	{"id": "job_keeper_2", "category": "job", "title": "Равновесие сумерек", "rank": "C", "giver": "aurelia", "steps": ["kill:gloam_stalker:5", "crystal:5", "miner_lamp:1", "talk:aurelia"], "reward": {"gold": 450, "exp": 280, "guild_points": 240, "item": "elixir_deepsight"}},
	{"id": "job_jack_1", "category": "job", "title": "На все руки мастер", "rank": "F", "giver": "marta", "steps": ["wood:6", "stone:4", "berry:6", "leather:2", "talk:marta"], "reward": {"gold": 110, "exp": 65, "guild_points": 75}},
	{"id": "job_jack_2", "category": "job", "title": "Караванная смекалка", "rank": "D", "giver": "mira", "steps": ["talk:marta", "ore:5", "herb:6", "hound_meat:4", "talk:mira"], "reward": {"gold": 360, "exp": 215, "guild_points": 190, "item": "battle_elixir"}},

	# --- ЛЕГЕНДЫ РАС И БАЙКИ (6 шт., F–C) ---
	{"id": "leg_cabbage_war", "category": "legend", "title": "Эхо Великого Капустного Похода", "rank": "F", "giver": "mira", "steps": ["talk:kain", "kill:ash_crawler:3", "berry:5", "wood:6", "talk:mira"], "reward": {"gold": 145, "exp": 90, "guild_points": 95, "item": "stew_hunter"}},
	{"id": "leg_four_roots", "category": "legend", "title": "Песнь Четырёх Корней", "rank": "E", "giver": "sylvia", "steps": ["herb:8", "wood:6", "talk:elara", "talk:sylvia"], "reward": {"gold": 195, "exp": 120, "guild_points": 125, "item": "potion_hp_greater"}},
	{"id": "leg_white_pack", "category": "legend", "title": "Клятва Белой Стаи", "rank": "D", "giver": "luna", "steps": ["kill:shadow_hound:6", "hound_fang:4", "talk:elder", "talk:luna"], "reward": {"gold": 300, "exp": 190, "guild_points": 170, "item": "upgrade_handle"}},
	{"id": "leg_moth_lantern", "category": "legend", "title": "Неугасимый фонарь сумерек", "rank": "D", "giver": "aurelia", "steps": ["crystal:4", "torch_resin:4", "kill:gloam_stalker:4", "talk:aurelia"], "reward": {"gold": 320, "exp": 205, "guild_points": 185, "item": "lantern_miner"}},
	{"id": "leg_singing_bottom", "category": "legend", "title": "Сказание о Поющем Золотом Дне", "rank": "C", "giver": "torin", "steps": ["kill:dread_miner:5", "gold_ore:3", "crystal:3", "talk:oleg", "talk:torin"], "reward": {"gold": 470, "exp": 295, "guild_points": 245, "item": "upgrade_armor_golem"}},
	{"id": "leg_dragon_oath", "category": "legend", "title": "Печать без имени", "rank": "C", "giver": "edward", "steps": ["kill:crystal_golem:4", "golem_core:2", "gold_ore:2", "talk:elder", "talk:edward"], "reward": {"gold": 490, "exp": 310, "guild_points": 260, "item": "battle_elixir"}},

	# --- ПОБОЧНЫЕ ЗАДАНИЯ ЖИТЕЛЕЙ И ДЕВ (26 шт., F–C) ---
	{"id": "sq_elder_1", "category": "side", "title": "Старые межевые столбы", "rank": "F", "giver": "elder", "steps": ["wood:10", "stone:4", "talk:elder"], "reward": {"gold": 55, "exp": 35, "guild_points": 40}},
	{"id": "sq_elder_2", "category": "side", "title": "Огоньки памяти", "rank": "D", "giver": "elder", "steps": ["miner_lamp:2", "torch_resin:3", "talk:tom", "talk:elder"], "reward": {"gold": 240, "exp": 150, "guild_points": 120, "item": "lantern_miner"}},
	{"id": "sq_edward_1", "category": "side", "title": "Потерянный устав", "rank": "E", "giver": "edward", "steps": ["kill:shadow_hound:5", "leather:4", "talk:edward"], "reward": {"gold": 130, "exp": 80, "guild_points": 90}},
	{"id": "sq_edward_2", "category": "side", "title": "Зачистка для обоза", "rank": "C", "giver": "edward", "steps": ["kill:crystal_golem:3", "kill:gloam_stalker:4", "talk:edward"], "reward": {"gold": 420, "exp": 260, "guild_points": 220, "item": "battle_elixir"}},
	{"id": "sq_marta_1", "category": "side", "title": "Секрет ягодного пирога", "rank": "F", "giver": "marta", "steps": ["berry:10", "herb:4", "talk:marta"], "reward": {"gold": 60, "exp": 35, "guild_points": 45, "item": "health_potion"}},
	{"id": "sq_marta_2", "category": "side", "title": "Заказ на пепельную руду", "rank": "E", "giver": "marta", "steps": ["ore:6", "stone:6", "talk:marta"], "reward": {"gold": 150, "exp": 90, "guild_points": 100}},
	{"id": "sq_marta_3", "category": "side", "title": "Война цен с Каменным Бродом", "rank": "C", "giver": "marta", "steps": ["talk:mira", "crystal:3", "leather:5", "talk:marta"], "reward": {"gold": 380, "exp": 220, "guild_points": 200, "item": "greater_potion"}},
	{"id": "sq_tom_1", "category": "side", "title": "Крыша не ждёт дождя", "rank": "F", "giver": "tom", "steps": ["wood:12", "torch_resin:2", "talk:tom"], "reward": {"gold": 70, "exp": 40, "guild_points": 50}},
	{"id": "sq_tom_2", "category": "side", "title": "Рукоять из старого дуба", "rank": "D", "giver": "tom", "steps": ["wood:10", "leather:4", "stalker_claw:2", "talk:tom"], "reward": {"gold": 260, "exp": 160, "guild_points": 140, "item": "upgrade_handle"}},
	{"id": "sq_anna_1", "category": "side", "title": "Утренний сбор", "rank": "F", "giver": "anna", "steps": ["herb:8", "berry:6", "talk:anna"], "reward": {"gold": 65, "exp": 40, "guild_points": 45, "item": "health_potion"}},
	{"id": "sq_anna_2", "category": "side", "title": "Лекарство от пепельного кашля", "rank": "D", "giver": "anna", "steps": ["kill:ash_crawler:4", "crawler_gland:3", "herb:6", "talk:anna"], "reward": {"gold": 250, "exp": 155, "guild_points": 130, "item": "potion_hp_greater"}},
	{"id": "sq_oleg_1", "category": "side", "title": "Дело кузнечной чести", "rank": "E", "giver": "oleg", "steps": ["ore:8", "stone:6", "talk:torin", "talk:oleg"], "reward": {"gold": 170, "exp": 105, "guild_points": 110, "item": "upgrade_blade_fang"}},
	{"id": "sq_oleg_2", "category": "side", "title": "Сердце каменного щита", "rank": "C", "giver": "oleg", "steps": ["golem_core:2", "ore:6", "crystal:3", "talk:oleg"], "reward": {"gold": 410, "exp": 250, "guild_points": 210, "item": "upgrade_armor_golem"}},
	{"id": "sq_boris_1", "category": "side", "title": "Чудище у тыквенной грядки", "rank": "F", "giver": "boris", "steps": ["kill:shadow_hound:3", "hound_fang:2", "talk:boris"], "reward": {"gold": 75, "exp": 45, "guild_points": 55}},
	{"id": "sq_boris_2", "category": "side", "title": "Сапоги для караула", "rank": "E", "giver": "boris", "steps": ["leather:6", "hound_meat:3", "talk:boris"], "reward": {"gold": 140, "exp": 85, "guild_points": 95, "item": "stew_hunter"}},
	{"id": "sq_sylvia_1", "category": "side", "title": "Шёпот старого дуба", "rank": "F", "giver": "sylvia", "steps": ["berry:6", "herb:6", "wood:4", "talk:sylvia"], "reward": {"gold": 80, "exp": 50, "guild_points": 60, "item": "health_potion"}},
	{"id": "sq_sylvia_2", "category": "side", "title": "Весточка сестре", "rank": "E", "giver": "sylvia", "steps": ["talk:elara", "herb:5", "talk:sylvia"], "reward": {"gold": 160, "exp": 100, "guild_points": 110, "item": "elixir_deepsight"}},
	{"id": "sq_luna_1", "category": "side", "title": "Спор на лучший ужин", "rank": "E", "giver": "luna", "steps": ["hound_meat:4", "berry:4", "talk:anna", "talk:luna"], "reward": {"gold": 175, "exp": 110, "guild_points": 115, "item": "stew_hunter"}},
	{"id": "sq_luna_2", "category": "side", "title": "След белой стаи", "rank": "D", "giver": "luna", "steps": ["kill:shadow_hound:6", "hound_fang:4", "leather:4", "talk:luna"], "reward": {"gold": 280, "exp": 175, "guild_points": 160, "item": "battle_elixir"}},
	{"id": "sq_aurelia_1", "category": "side", "title": "Фонари для заблудившихся", "rank": "D", "giver": "aurelia", "steps": ["torch_resin:4", "crystal:3", "kill:gloam_stalker:4", "talk:aurelia"], "reward": {"gold": 300, "exp": 190, "guild_points": 175, "item": "lantern_miner"}},
	{"id": "sq_aurelia_2", "category": "side", "title": "Стеклянная песня", "rank": "C", "giver": "aurelia", "steps": ["crystal:6", "stalker_claw:3", "talk:aurelia"], "reward": {"gold": 440, "exp": 270, "guild_points": 230, "item": "elixir_deepsight"}},
	{"id": "sq_mira_1", "category": "side", "title": "Таверна без мяса — не таверна!", "rank": "E", "giver": "mira", "steps": ["hound_meat:5", "berry:6", "herb:4", "talk:mira"], "reward": {"gold": 165, "exp": 100, "guild_points": 110, "item": "stew_hunter"}},
	{"id": "sq_torin_1", "category": "side", "title": "Камень из ущелья", "rank": "D", "giver": "torin", "steps": ["kill:ash_crawler:5", "stone:8", "ore:6", "talk:torin"], "reward": {"gold": 290, "exp": 180, "guild_points": 165, "item": "pickaxe_iron"}},
	{"id": "sq_elara_1", "category": "side", "title": "Сбежавшая настойка", "rank": "E", "giver": "elara", "steps": ["herb:8", "crystal:2", "jelly_crawler:1", "talk:elara"], "reward": {"gold": 185, "exp": 115, "guild_points": 120, "item": "greater_potion"}},
	{"id": "sq_kain_1", "category": "side", "title": "Стратегический подвиг", "rank": "F", "giver": "kain", "steps": ["kill:shadow_hound:3", "hound_fang:2", "talk:kain"], "reward": {"gold": 85, "exp": 55, "guild_points": 65}},
	{"id": "sq_kain_2", "category": "side", "title": "Свободу посудомойщику!", "rank": "C", "giver": "kain", "steps": ["ore:5", "crystal:3", "talk:mira", "talk:kain"], "reward": {"gold": 360, "exp": 220, "guild_points": 195, "item": "lockpick_stalker"}},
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
