## Живой класс — scripts/forest_maidens_data.gd (class_name ForestMaidensData). Здесь class_name снят, чтобы не было дубля в кэше классов.
extends RefCounted

## Данные 3 лесных монстро-дев (полностью мирное фэнтези без 18+):
## Сильвия (дриада), Луна (волчица-следопыт), Аурелия (хранительница-мотылёк).
## Поддерживает до 20 уникальных PNG-портретов (авто-нарезка листов + отдельные PNG).

const PORTRAIT_DIR: String = "res://assets/sprites_new/portraits/maidens/"
const MAP_SHEET_PATH: String = "res://assets/sprites_new/npcs/forest_maidens_map.png"
const MAP_SHEET_COLS: int = 8
const MAP_SHEET_ROWS: int = 3

const MAIDENS: Dictionary = {
	"sylvia": {
		"id": "sylvia",
		"name": "Сильвия",
		"title": "Лесная дриада",
		"full_label": "Дриада Сильвия",
		"zone": "forest_2",
		"cell": Vector2i(48, 44),
		"accent": Color(0.46, 0.90, 0.56, 1.0),
		"map_row": 0,
		"sheet_file": "sylvia_sheet.png",
		"sheet_cols": 3,
		"sheet_rows": 2,
		"expressions": {
			"neutral": Vector2i(0, 0),
			"happy": Vector2i(1, 0),
			"surprised": Vector2i(2, 0),
			"shy": Vector2i(0, 1),
			"serious": Vector2i(1, 1),
			"wink": Vector2i(2, 1),
		},
		"gifts": ["berry", "herb"],
		"blessing_title": "Благословение дубравы",
		"blessing_desc": "Полностью восстанавливает HP и дарит свежие травы (1 раз в день)",
		"blessing_reward": {"heal_full": true, "item": "herb", "count": 2},
		"intro": [
			{"mood": "surprised", "text": "Ой... Человек из Осколья? Давно сюда не заходил никто, кто не ломает ветки на бегу."},
			{"mood": "neutral", "text": "Я Сильвия. Присматриваю за Тихой дубравой, пока корни ещё помнят старый покой."},
			{"mood": "wink", "text": "Если принесёшь мне лесных ягод или трав — всегда помогу залечить раны в пути."},
		],
		"chats": [
			[
				{"mood": "neutral", "text": "Слушаешь, как шумит листва? Деревья всегда предупреждают, если стая гончих подходит к опушке."},
				{"mood": "serious", "text": "С тех пор как Печать треснула, звери на востоке стали беспокойными. Не забывай проверять экипировку."},
				{"mood": "happy", "text": "Зато здесь, в дубраве, воздух чистый. Отдыхай сколько нужно, Антонио."},
			],
			[
				{"mood": "shy", "text": "Знаешь, мне нравится, как аккуратно ты собираешь травы. Старый кузнец говорил, что твой отец был таким же."},
				{"mood": "surprised", "text": "Ой, я не сболтнула лишнего? Просто лес долго хранит память о добрых путниках."},
				{"mood": "wink", "text": "Заглядывай почаще — расскажу, где ягоды спеют быстрее всего."},
			],
			[
				{"mood": "happy", "text": "Сегодня на опушке распустились белые цветы — верный знак, что день будет удачным!"},
				{"mood": "neutral", "text": "Если решишь рубить деревья на дрова, выбирай старые стволы — молодые побеги пусть крепнут."},
				{"mood": "wink", "text": "Пусть дубрава бережёт твои шаги."},
			],
		],
		"lore_chat": [
			{"mood": "serious", "text": "Десять лет назад земля под корнями дрожала всю ночь. Листья потемнели на востоке за один рассвет."},
			{"mood": "neutral", "text": "Твой отец приходил сюда с тетрадью и чертил руны прямо на коре упавшего дуба, чтобы удержать тьму от Осколья."},
			{"mood": "shy", "text": "Мы, духи леса, редко доверяем людям... но тебе я верю. Ты вернёшь покой этим тропам."},
			{"mood": "happy", "text": "Если станет совсем тяжело — возвращайся в дубраву. Здесь у тебя всегда есть друг."},
		],
		"gift_react": [
			{"mood": "surprised", "text": "Это мне? Какие свежие — ещё роса не успела высохнуть!"},
			{"mood": "shy", "text": "Спасибо, Антонио... Так приятно, когда о дубраве кто-то заботится."},
			{"mood": "happy", "text": "Я посажу часть этих семян у родника!"},
		],
		"blessing_chat": [
			{"mood": "neutral", "text": "Постой спокойно секунду... пусть тёплый ветер дубравы снимет усталость."},
			{"mood": "wink", "text": "Готово! И возьми с собой пучок свежих целебных трав — в походе пригодятся."},
		],
	},

	"luna": {
		"id": "luna",
		"name": "Луна",
		"title": "Волчица-следопыт",
		"full_label": "Следопыт Луна",
		"zone": "hound_forest",
		"cell": Vector2i(14, 24),
		"accent": Color(0.95, 0.78, 0.38, 1.0),
		"map_row": 1,
		"sheet_file": "luna_sheet.png",
		"sheet_cols": 4,
		"sheet_rows": 2,
		"expressions": {
			"neutral": Vector2i(0, 0),
			"happy": Vector2i(1, 0),
			"surprised": Vector2i(2, 0),
			"curious": Vector2i(3, 0),
			"shy": Vector2i(0, 1),
			"serious": Vector2i(1, 1),
			"alert": Vector2i(2, 1),
			"wink": Vector2i(3, 1),
		},
		"gifts": ["hound_meat", "hound_fang", "leather"],
		"blessing_title": "Охотничий привал",
		"blessing_desc": "Восстанавливает силы и даёт запас походного мяса (1 раз в день)",
		"blessing_reward": {"heal_full": true, "item": "hound_meat", "count": 2},
		"intro": [
			{"mood": "alert", "text": "Стой-стой! Тише шагай, парень — ты мне всю засаду распугаешь."},
			{"mood": "curious", "text": "Хм? Значок гильдии Осколья? Я Луна, следопыт этих угодий."},
			{"mood": "happy", "text": "Теневые гончие — не мои сородичи, а искажённые твари Бездны. Если поможешь проредить их стаи, я в долгу не останусь!"},
		],
		"chats": [
			[
				{"mood": "serious", "text": "Запомни правило угодий: когда гончая приседает перед рывком — не стой на линии, делай шаг вбок."},
				{"mood": "wink", "text": "А после боя не забудь пройтись охотничьим ножом — шкура и клыки у Бориса с руками оторвут!"},
			],
			[
				{"mood": "curious", "text": "Слушай, у тебя в Осколье правда делают ягодное рагу у травницы Анны?"},
				{"mood": "shy", "text": "Не то чтобы я напрашивалась в гости... просто в лесу на одном вяленом мясе скучновато."},
				{"mood": "happy", "text": "Ладно, добудем трофеи — и посмотрим, кто лучший охотник!"},
			],
			[
				{"mood": "surprised", "text": "Ого, ты уже уверенно держишь клинок! Даже шаг стал тише."},
				{"mood": "neutral", "text": "Если пойдёшь дальше на восток, к Пепельному перевалу — берегись ползунов, их панцирь крепче железа."},
				{"mood": "wink", "text": "Держи ухо востро, напарник!"},
			],
		],
		"lore_chat": [
			{"mood": "serious", "text": "Раньше в этих лесах охотились и люди, и зверолюды — мы держали границу вместе."},
			{"mood": "alert", "text": "Потом из-под северной шахты потянуло пеплом, и часть зверей сошла с ума. Моя стая ушла далеко на запад."},
			{"mood": "shy", "text": "Я осталась сторожить тропу, чтобы тьма не прорвалась к деревне. Одному в лесу тоскливо, если честно..."},
			{"mood": "happy", "text": "Хорошо, что ты здесь, Антонио. С тобой эти угодья снова кажутся живыми!"},
		],
		"gift_react": [
			{"mood": "surprised", "text": "Ух ты! Настоящая добыча охотника — и прямо мне?"},
			{"mood": "happy", "text": "Ха! Вот это дело! Спасибо, Антонио, сегодня у меня будет пир у костра!"},
			{"mood": "shy", "text": "Только не говори никому, что я так обрадовалась, ладно?"},
		],
		"blessing_chat": [
			{"mood": "neutral", "text": "Садись на минуту к моему привалу, переведи дух и проверь ремни."},
			{"mood": "wink", "text": "Держи пару лучших кусков с охоты — пригодится для сытного рагу!"},
		],
	},

	"aurelia": {
		"id": "aurelia",
		"name": "Аурелия",
		"title": "Хранительница Сумеречной рощи",
		"full_label": "Хранительница Аурелия",
		"zone": "gloam_grove",
		"cell": Vector2i(28, 24),
		"accent": Color(0.76, 0.62, 1.00, 1.0),
		"map_row": 2,
		"sheet_file": "aurelia_sheet.png",
		"sheet_cols": 3,
		"sheet_rows": 2,
		"expressions": {
			"neutral": Vector2i(0, 0),
			"happy": Vector2i(1, 0),
			"surprised": Vector2i(2, 0),
			"shy": Vector2i(0, 1),
			"serious": Vector2i(1, 1),
			"wink": Vector2i(2, 1),
		},
		"gifts": ["crystal", "torch_resin", "herb"],
		"blessing_title": "Свет крыльев сумерек",
		"blessing_desc": "Восстанавливает HP и дарит смоляной факел для глубин (1 раз в день)",
		"blessing_reward": {"heal_full": true, "item": "torch_resin", "count": 2},
		"intro": [
			{"mood": "surprised", "text": "Ах... фонарь в Сумеречной роще? Как красиво мерцает твой огонёк."},
			{"mood": "neutral", "text": "Приветствую, путник. Я Аурелия — изучаю древние кристаллы и отсветы Печати среди этих деревьев."},
			{"mood": "wink", "text": "Не бойся меня: я не люблю сражений, но с радостью помогу светлым словом и факелом."},
		],
		"chats": [
			[
				{"mood": "neutral", "text": "Кристаллы в Сумеречной роще тихо поют по ночам. Это эхо старого заклинания, что держало Разлом."},
				{"mood": "serious", "text": "Сталкеры чувствуют свет и выходят на него из тени — не подпускай их со спины."},
				{"mood": "happy", "text": "Но пока горит твой огонёк, роща не сможет тебя запутать."},
			],
			[
				{"mood": "shy", "text": "Извини, я опять засмотрелась на искру твоего амулета... Мотыльков всегда тянет к тёплому свету."},
				{"mood": "wink", "text": "Если найдёшь в шахте редкие кристаллы или смолу — покажи мне, ладно?"},
			],
			[
				{"mood": "surprised", "text": "Ты добирался до глубинных ярусов шахты? Там, говорят, даже факелы горят холодным огнём."},
				{"mood": "serious", "text": "Береги себя там, Антонио. Без света и зелий в глубины лучше не спускаться."},
				{"mood": "neutral", "text": "Я всегда буду ждать твоих рассказов здесь, под сумеречной кроной."},
			],
		],
		"lore_chat": [
			{"mood": "serious", "text": "За восточной границей этой рощи лежит Перевал Бездны. Там воздух тяжёлый, как перед грозой."},
			{"mood": "neutral", "text": "Когда-то твой отец оставил мне страницу из дневника о Свете Печати. Он верил, что Разлом можно закрыть навсегда."},
			{"mood": "shy", "text": "Я берегу эти записи... и очень рада, что встретила тебя. У тебя те же добрые глаза."},
			{"mood": "wink", "text": "Когда будешь готов идти к Разлому — приходи за моим благословением. Свет проведёт тебя сквозь тьму."},
		],
		"gift_react": [
			{"mood": "surprised", "text": "Ох! Как оно переливается... Это подарок для меня?"},
			{"mood": "shy", "text": "Благодарю тебя, Антонио... Я сохраню его рядом со своими книгами."},
			{"mood": "happy", "text": "В роще сразу стало чуточку светлее!"},
		],
		"blessing_chat": [
			{"mood": "wink", "text": "Пусть пыльца сумеречного света укроет твои раны и осветит дорогу."},
			{"mood": "happy", "text": "Возьми ещё пару смоляных факелов — пригодятся в тёмных штреках!"},
		],
	},
}

static var _portrait_cache: Dictionary = {}


## Возвращает Texture2D нужной эмоции:
## 1) сначала ищет отдельный файл portraits/maidens/<id>_<mood>.png;
## 2) если отдельного файла нет — автоматически вырезает нужную ячейку из общего листа через AtlasTexture.
static func get_portrait(maiden_id: String, mood: String = "neutral") -> Texture2D:
	var cache_key := maiden_id + ":" + mood
	if _portrait_cache.has(cache_key):
		return _portrait_cache[cache_key]

	if not MAIDENS.has(maiden_id):
		return null

	var single_path := "%s%s_%s.png" % [PORTRAIT_DIR, maiden_id, mood]
	if ResourceLoader.exists(single_path):
		var single_tex := load(single_path) as Texture2D
		if single_tex != null:
			_portrait_cache[cache_key] = single_tex
			return single_tex

	var cfg: Dictionary = MAIDENS[maiden_id]
	var sheet_path := PORTRAIT_DIR + String(cfg["sheet_file"])
	if not ResourceLoader.exists(sheet_path):
		return null

	var sheet_tex := load(sheet_path) as Texture2D
	if sheet_tex == null:
		return null

	var expr_map: Dictionary = cfg["expressions"]
	var cell: Vector2i = expr_map.get(mood, expr_map.get("neutral", Vector2i.ZERO))
	var cols: int = maxi(1, int(cfg["sheet_cols"]))
	var rows: int = maxi(1, int(cfg["sheet_rows"]))
	var cw: float = float(sheet_tex.get_width()) / float(cols)
	var ch: float = float(sheet_tex.get_height()) / float(rows)

	var atlas := AtlasTexture.new()
	atlas.atlas = sheet_tex
	atlas.region = Rect2(float(cell.x) * cw, float(cell.y) * ch, cw, ch)
	_portrait_cache[cache_key] = atlas
	return atlas


## Возвращает спрайт стоящей монстро-девы на карте (из отдельного файла или из общего листа).
static func get_map_sprite(maiden_id: String) -> Texture2D:
	if not MAIDENS.has(maiden_id):
		return null
	var single_path := "res://assets/sprites_new/npcs/%s_map.png" % maiden_id
	if ResourceLoader.exists(single_path):
		return load(single_path) as Texture2D
	if not ResourceLoader.exists(MAP_SHEET_PATH):
		return get_portrait(maiden_id, "neutral")
	var sheet := load(MAP_SHEET_PATH) as Texture2D
	if sheet == null:
		return null
	var row: int = int(MAIDENS[maiden_id]["map_row"])
	var cw: float = float(sheet.get_width()) / float(MAP_SHEET_COLS)
	var ch: float = float(sheet.get_height()) / float(MAP_SHEET_ROWS)
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(0.0, float(row) * ch, cw, ch)
	return atlas
