class_name NpcSocialData
extends RefCounted
## Социальные данные, портреты (3x2), подарки и idle-реплики для всех 14 NPC
## (7 жителей Осколья + 4 жителя Каменного Брода + 3 хранителя Востока).
## Лесные девы (sylvia, luna, aurelia) остаются в ForestMaidensData.
## Сценарий Gemini, часть 3 (2026-12-08): данные как в ответе.
##
## ПРИМИРЕНИЕ С SocialVillageLife (внедрение 2026-12-08):
## NpcSocialData — СЛОЙ ДАННЫХ, а не второй трекер доверия. У 7 жителей
## доверие 0..100, подарки и бонусы остаются в SocialVillageLife (PROFILES);
## этот файл НЕ даёт жителям бонусов и НЕ дублирует их подарки.
## У 7 НОВЫХ NPC доверие 0..5 живёт здесь (статика + сейв, см. save_data):
## разговор 1 раз в день +1, любимый подарок 1 раз в день +1. Механика —
## по образцу дев (доверие 0..5, дневные лимиты), в ответе Gemini чисел нет.
## Сохранение: SocialVillageLife.save_data/load_data кладут сюда секцию
## "npc_social" в тот же "social_village" (main.gd не правится).

const PORTRAIT_DIR: String = "res://assets/sprites_new/portraits/npcs/"
const SHEET_COLS: int = 3
const SHEET_ROWS: int = 2

## 7 жителей Осколья — доверие 0..100 в SocialVillageLife.
const VILLAGER_IDS: Array[String] = ["elder", "edward", "marta", "tom", "anna", "oleg", "boris"]
## 7 новых NPC — доверие 0..5 здесь.
const NEW_NPC_IDS: Array[String] = ["mira", "torin", "elara", "kain", "garrick", "lyra", "veyra"]
const MAX_TRUST_NEW: int = 5

const EXPRESSIONS: Dictionary = {
	"neutral": Vector2i(0, 0),
	"happy": Vector2i(1, 0),
	"surprised": Vector2i(2, 0),
	"shy": Vector2i(0, 1),
	"serious": Vector2i(1, 1),
	"wink": Vector2i(2, 1),
}

const TRUST_TITLES: Array[String] = [
	"Незнакомец",
	"Знакомый",
	"Товарищ",
	"Надёжный друг",
	"Близкий союзник",
	"Хранитель клятвы",
]

## Любимые подарки (только базовые ID из BRIEF + опциональные gift_*).
const GIFTS: Dictionary = {
	"elder": ["herb", "berry", "gift_moon_tea"],
	"edward": ["crystal", "gold_ore", "gift_dew_crystal"],
	"marta": ["berry", "leather", "gift_honey_pie", "gift_amber_comb"],
	"tom": ["wood", "torch_resin", "gift_scarf_scout"],
	"anna": ["herb", "berry", "crystal", "gift_forest_wreath", "gift_moon_tea"],
	"oleg": ["ore", "gold_ore", "golem_core"],
	"boris": ["hound_meat", "hound_fang", "stew_hunter", "gift_wolf_charm"],
	"mira": ["hound_meat", "berry", "gift_honey_pie", "gift_amber_comb"],
	"torin": ["ore", "gold_ore", "crystal", "golem_core"],
	"elara": ["herb", "crystal", "jelly_crawler", "gift_forest_wreath", "gift_moon_tea"],
	"kain": ["stew_hunter", "health_potion", "gift_honey_pie", "gift_scarf_scout"],
	"garrick": ["hound_meat", "stew_hunter", "leather", "gift_scarf_scout"],
	"lyra": ["crystal", "torch_resin", "miner_lamp", "gift_star_brooch", "gift_dew_crystal"],
	"veyra": ["crystal", "gold_ore", "reaper_essence", "gift_moon_tea", "gift_star_brooch"],
}

## Реакции на любимый подарок (формат DialogWindow2).
const GIFT_REACTIONS: Dictionary = {
	"elder": {"mood": "happy", "text": "Вот порадовал старика! Заварим вечером, посидим как в старые добрые времена."},
	"edward": {"mood": "shy", "text": "Мне?.. Благодарю, Антонио. Давно никто не приносил ничего просто так, без отчёта."},
	"marta": {"mood": "happy", "text": "Ой, балуешь ты меня! Держи в ответ улыбку — и наценку тебе точно не подниму!"},
	"tom": {"mood": "happy", "text": "Хорошая вещь. Пригодится в деле. Спасибо, парень."},
	"anna": {"mood": "happy", "text": "Какая прелесть! Сразу найду этому лучшее место у себя в мастерской!"},
	"oleg": {"mood": "wink", "text": "Ха! Вот это подарок по-мужски! Сразу видно — понимаешь толк в деле!"},
	"boris": {"mood": "happy", "text": "Ух ты! Стража Осколья официально объявляет тебя почётным героем дня!"},
	"mira": {"mood": "wink", "text": "Знаешь, как растопить сердце лисицы! Заглядывай на ужин — лучшая порция твоя."},
	"torin": {"mood": "happy", "text": "Клянусь бородой, отменный выбор! Уважаешь ремесло — уважаю и тебя!"},
	"elara": {"mood": "surprised", "text": "Ой-ой-ой, это правда мне?! Сейчас попробую… кхм, то есть поставлю в коллекцию!"},
	"kain": {"mood": "happy", "text": "О! Настоящий дар от коллеги по Гильдии! Клянусь, когда разбогатею — отдарюсь вдвойне!"},
	"garrick": {"mood": "happy", "text": "Хар-ха! Вот это щедрость! Спасибо, друг — в походе такое на вес золота!"},
	"lyra": {"mood": "surprised", "text": "Ах, как красиво играет свет! Благодарю, Антонио, запишу это в свой каталог чудес!"},
	"veyra": {"mood": "happy", "text": "Тёплый жест, сын Марко. Архив хранит камни, но сердце хранит именно такие дары."},
}

## Реплики по фазам дня: dawn / day / dusk / night.
const IDLE_BY_PHASE: Dictionary = {
	"elder": {
		"dawn": "Роса сегодня густая — к ясному дню, сынок.",
		"day": "Загляни на доску в гильдию, дел всегда хватает.",
		"dusk": "Солнце садится, пора печи растапливать.",
		"night": "Не броди по темноте без фонаря, Антонио.",
	},
	"edward": {
		"dawn": "Ранний подъём — привычка живого авантюриста.",
		"day": "Проверь броню и зелья перед выходом за околицу.",
		"dusk": "День прошёл без потерь — уже хорошая весть.",
		"night": "Устав отдыхает, когда спят монстры. А они не спят.",
	},
	"marta": {
		"dawn": "Только ставни открыла — а ты уже на ногах!",
		"day": "Свежий товар, честная цена! Что приглядел?",
		"dusk": "Подвожу счета за день… ох, ноги гудят.",
		"night": "Лавка закрывается, герой, иди выспись наконец!",
	},
	"tom": {
		"dawn": "С утра дерево режется ровно. Тихо.",
		"day": "Нужен прочный верстак или факелы в дорогу — заходи.",
		"dusk": "Закат красный. В шахте сейчас холодно.",
		"night": "Спи. Ночью глубина слишком громко зовёт.",
	},
	"anna": {
		"dawn": "На рассвете травы пахнут слаще всего.",
		"day": "Не забывай про зелья — лечить царапины проще, чем переломы.",
		"dusk": "Поставлю чайник с мятой, заходи на огонёк.",
		"night": "Ночью даже цветы спят. Отдохни и ты.",
	},
	"oleg": {
		"dawn": "Горн уже раздул — железо ждать не любит!",
		"day": "Стучи, пока горячо! Меч не погнул?",
		"dusk": "Ох, настучался за день… кружку б кваса!",
		"night": "Наковальня остывает. До утра, парень.",
	},
	"boris": {
		"dawn": "Пост принял! Ни одна мышь не проскочила!",
		"day": "Всё спокойно! Если что — я сразу свистну!",
		"dusk": "Тени длиннеют… кхм, держи меч поближе.",
		"night": "Кто идёт?! А, Антонио… не пугай так стражу!",
	},
	"mira": {
		"dawn": "Булочки из печи! А Каин всё ещё спит…",
		"day": "Свежие слухи из Златоврата — за кружку чая!",
		"dusk": "Караванщики съезжаются — сейчас будет жарко!",
		"night": "У брода фонари горят до самого утра.",
	},
	"torin": {
		"dawn": "Гномы встают раньше солнца, парень.",
		"day": "Руда сама себя не выкопает — бери кирку!",
		"dusk": "Хорошая смена. Борода вся в саже.",
		"night": "Ночью только дурак без лампы в забой лезет.",
	},
	"elara": {
		"dawn": "Цветочки проснулись! Доброе утро!",
		"day": "Осторожно, пол слегка липкий от нового сиропа!",
		"dusk": "Мои светящиеся травы наконец зажглись!",
		"night": "Хи-хи, ночью склянки выглядят как звёзды!",
	},
	"kain": {
		"dawn": "Утро? Уже?! Я только прилёг после… тренировок!",
		"day": "Если спросят — я на секретном задании S-ранга!",
		"dusk": "Пора ужинать… надеюсь, Мира забыла про долг.",
		"night": "В темноте водятся монстры! Я останусь сторожить камин!",
	},
	"garrick": {
		"dawn": "Свежий ветер с востока! Хорошее утро для разведки.",
		"day": "Держи щит выше, друг — на кряже сталкеры хитрые.",
		"dusk": "Разводим костёр! Похлёбка сама себя не сварит.",
		"night": "Стой ближе к огню — в пустошах ночью стыло.",
	},
	"lyra": {
		"dawn": "На рассвете шпили звучат особенно чисто!",
		"day": "Тише-тише, я записываю резонанс третьего кристалла!",
		"dusk": "Смотри, как кристаллы ловят последний луч солнца…",
		"night": "Ночью в шпилях светлее, чем днём! Красота!",
	},
	"veyra": {
		"dawn": "Ещё один рассвет над древними камнями Края Печати.",
		"day": "Тишина Архива хранит больше ответов, чем любой клинок.",
		"dusk": "Сумерки мягко ложатся на старые камни.",
		"night": "Звёзды помнят клятву трёхсотлетней давности.",
	},
}

## Пост-финальные реплики (после закрытия story_10 / story_16).
const POSTGAME_LINES: Dictionary = {
	"elder": "Деревня снова дышит полной грудью, сынок. Спасибо тебе.",
	"edward": "Впервые за десять лет я спал без кошмаров. Марко гордился бы тобой.",
	"marta": "Караваны из Златоврата просят удвоить поставки! Мы разбогатеем!",
	"tom": "Поставил на столе две кружки — за живых и за ушедших. Легче стало.",
	"anna": "С востока больше не тянет пеплом — даже цветы у крыльца зацвели пышнее!",
	"oleg": "Мы с Торином поспорили, кто выкует лучший памятный знак для тракта!",
	"boris": "Теперь я командир ополчения! Правда, в ополчении пока только я… но начало положено!",
	"mira": "Народ валом валит по открытому тракту! Придётся расширять зал!",
	"torin": "Золотое дно поёт спокойно. Хорошая работа, проходчик.",
	"elara": "Мы с Сильвией наконец встретились на полпути! Я принесла ей мятный сироп!",
	"kain": "Я всем в таверне рассказал, как МЫ закрыли Разлом! Не благодари!",
	"garrick": "Восточный тракт чист — скоро поведём первый большой караван в Осколье!",
	"lyra": "Мы с Аурелией снова вместе… Спасибо тебе за это чудо, Антонио.",
	"veyra": "Новый Договор скреплён. Ты свободен идти туда, куда зовёт дорога.",
}

static var _portrait_cache: Dictionary = {}
## Доверие 0..5 только для 7 новых NPC (жители — в SocialVillageLife).
static var _trust_new: Dictionary = {}
static var _gifted_day: Dictionary = {}


static func is_new_npc(npc_id: String) -> bool:
	return npc_id in NEW_NPC_IDS


static func has_portrait(npc_id: String) -> bool:
	return ResourceLoader.exists("%s%s_sheet.png" % [PORTRAIT_DIR, npc_id])


static func get_portrait(npc_id: String, mood: String = "neutral") -> Texture2D:
	var key := npc_id + ":" + mood
	if _portrait_cache.has(key):
		return _portrait_cache[key]

	var single_path := "%s%s_%s.png" % [PORTRAIT_DIR, npc_id, mood]
	if ResourceLoader.exists(single_path):
		var single_tex := load(single_path) as Texture2D
		if single_tex != null:
			_portrait_cache[key] = single_tex
			return single_tex

	var sheet_path := "%s%s_sheet.png" % [PORTRAIT_DIR, npc_id]
	if not ResourceLoader.exists(sheet_path):
		return null

	var sheet_tex := load(sheet_path) as Texture2D
	if sheet_tex == null:
		return null

	var cell: Vector2i = EXPRESSIONS.get(mood, Vector2i.ZERO)
	var cw: float = float(sheet_tex.get_width()) / float(SHEET_COLS)
	var ch: float = float(sheet_tex.get_height()) / float(SHEET_ROWS)

	var atlas := AtlasTexture.new()
	atlas.atlas = sheet_tex
	atlas.region = Rect2(float(cell.x) * cw, float(cell.y) * ch, cw, ch)
	_portrait_cache[key] = atlas
	return atlas


static func is_liked_gift(npc_id: String, item_id: String) -> bool:
	var list: Array = GIFTS.get(npc_id, [])
	return item_id in list


static func get_gift_reaction(npc_id: String, liked: bool) -> Dictionary:
	if liked and GIFT_REACTIONS.has(npc_id):
		return GIFT_REACTIONS[npc_id]
	return {"mood": "neutral", "text": "Спасибо, Антонио — пригодится в хозяйстве."}


static func get_trust_title(trust_level: int) -> String:
	var idx := clampi(trust_level, 0, TRUST_TITLES.size() - 1)
	return TRUST_TITLES[idx]


static func get_idle_line(npc_id: String, phase_name: String, is_postgame: bool = false) -> String:
	if is_postgame and POSTGAME_LINES.has(npc_id) and randf() < 0.45:
		return String(POSTGAME_LINES[npc_id])
	var phases: Dictionary = IDLE_BY_PHASE.get(npc_id, {})
	return String(phases.get(phase_name.to_lower(), phases.get("day", "Доброго пути, Антонио.")))


## --- Доверие 0..5 новых NPC (только NEW_NPC_IDS) ---

static func get_trust(npc_id: String) -> int:
	return clampi(int(_trust_new.get(npc_id, 0)), 0, MAX_TRUST_NEW)


static func add_trust(npc_id: String, delta: int) -> int:
	if not is_new_npc(npc_id) or delta == 0:
		return get_trust(npc_id)
	var next_v: int = clampi(get_trust(npc_id) + delta, 0, MAX_TRUST_NEW)
	_trust_new[npc_id] = next_v
	return next_v


static func save_data() -> Dictionary:
	return {
		"trust_new": _trust_new.duplicate(),
		"gifted_day": _gifted_day.duplicate(),
	}


static func load_data(d: Dictionary) -> void:
	_trust_new.clear()
	_gifted_day.clear()
	for k in Dictionary(d.get("trust_new", {})).keys():
		var nid := String(k)
		if is_new_npc(nid):
			_trust_new[nid] = clampi(int(Dictionary(d.get("trust_new", {})).get(k, 0)), 0, MAX_TRUST_NEW)
	for k in Dictionary(d.get("gifted_day", {})).keys():
		if is_new_npc(String(k)):
			_gifted_day[String(k)] = int(Dictionary(d.get("gifted_day", {})).get(k, -1))


static func reset() -> void:
	_trust_new.clear()
	_gifted_day.clear()
	_portrait_cache.clear()


## Социальные кнопки для панели жителя (main._resident_actions, Фаза Б):
## любимый подарок (+1 к доверию 1 раз в день).
## Жителям (VILLAGER_IDS) НЕ давать: их кнопки строит SocialVillageLife.
static func build_new_npc_actions(game: Node, npc_id: String) -> Array:
	if not is_new_npc(npc_id):
		return []
	var out: Array = []
	var day: int = TimeSystem.get_day()
	var trust: int = get_trust(npc_id)

	# 1) Любимый подарок из сумки (1 раз в день, +1 к доверию)
	var gifted_today: bool = int(_gifted_day.get(npc_id, -1)) == day
	var best_gift: String = ""
	for g_var: Variant in Array(GIFTS.get(npc_id, [])):
		var gid: String = String(g_var)
		if Inventory.get_count(gid) >= 1:
			best_gift = gid
			break
	if best_gift != "":
		var gname: String = String(Inventory.get_item_info(best_gift).get("name", best_gift))
		out.append({
			"label": "Подарить: %s — %s" % [gname, "подарок уже был сегодня" if gifted_today else "+1 к доверию"],
			"disabled": gifted_today or trust >= MAX_TRUST_NEW,
			"action": func() -> void:
				if Inventory.remove_item(best_gift, 1):
					_gifted_day[npc_id] = day
					add_trust(npc_id, 1)
					var react: Dictionary = get_gift_reaction(npc_id, true)
					var rtext: String = "%s: «%s» (Доверие: %d/5 — %s)" % [
						NpcIdentity.get_display_name(npc_id), String(react.get("text", "")),
						get_trust(npc_id), get_trust_title(get_trust(npc_id))]
					var hud: Node = game.get("hud") as Node
					if hud != null and hud.has_method("show_story_dialogue"):
						hud.show_story_dialogue(
							[{"speaker": npc_id, "text": String(react.get("text", "")), "mood": String(react.get("mood", "neutral"))}],
							func() -> void:
								if game.has_method("show_message"):
									game.show_message(rtext))
					elif game.has_method("show_message"):
						game.show_message(rtext),
		})
	else:
		var fav_names: Array[String] = []
		for g_var: Variant in Array(GIFTS.get(npc_id, [])):
			fav_names.append(String(Inventory.get_item_info(String(g_var)).get("name", String(g_var))))
		out.append({
			"label": "Подарок жителю — любит: %s" % ", ".join(fav_names),
			"disabled": true,
			"action": func() -> void: pass,
		})

	return out
