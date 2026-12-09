class_name ForestMaidensData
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
				{"mood": "neutral", "text": "Слушаешь, как шумит листва? Корни издалека чуют, когда в дальних угодьях просыпается стая гончих."},
				{"mood": "serious", "text": "С тех пор как Печать треснула, звери на востоке стали беспокойными. Не забывай проверять экипировку."},
				{"mood": "happy", "text": "Зато здесь, в дубраве, воздух чистый. Отдыхай сколько нужно, друг."},
			],
			[
				{"mood": "shy", "text": "Знаешь, мне нравится, как аккуратно ты собираешь травы. Давно сюда заходил один путник из Осколья — он так же бережно относился к лесу."},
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
			{"mood": "neutral", "text": "Ещё до той страшной ночи твой отец приходил сюда с тетрадью и чертил руны прямо на коре упавшего дуба, чтобы удержать тьму от Осколья."},
			{"mood": "shy", "text": "Мы, духи леса, редко доверяем людям... но тебе я верю. Ты вернёшь покой этим тропам."},
			{"mood": "happy", "text": "Если станет совсем тяжело — возвращайся в дубраву. Здесь у тебя всегда есть друг."},
		],
		"gift_react": [
			{"mood": "surprised", "text": "Это мне? Какие свежие — ещё роса не успела высохнуть!"},
			{"mood": "shy", "text": "Спасибо... Так приятно, когда о дубраве кто-то заботится."},
			{"mood": "happy", "text": "Я высажу часть у пруда — пусть дубрава станет ещё пышнее!"},
		],
		"blessing_chat": [
			{"mood": "neutral", "text": "Постой спокойно секунду... пусть тёплый ветер дубравы снимет усталость."},
			{"mood": "wink", "text": "Готово! И возьми с собой пучок свежих целебных трав — в походе пригодятся."},
		],
		"house_zone": "sylvia_house",
		"house_cell": Vector2i(8, 5),
		"outdoors_hours": [6, 20],
		"home_chats": [
			[
				{"mood": "neutral", "text": "Вечером я сушу травы у окна, чтобы к рассвету отвары не потеряли силу."},
				{"mood": "happy", "text": "Заходи погреться, когда в лесу сгущаются сумерки."},
			],
		],
		"activity": {
			"title": "Собрать травы вместе с Сильвией",
			"desc": "Совместный обход дубравы (+2 ягоды, +1 трава, 1 раз в день)",
			"min_trust": 1,
			"rewards": [{"item": "berry", "count": 2}, {"item": "herb", "count": 1}],
			"follow": false,
			"fact": "вместе собирали травы в дубраве",
			"chat": [
				{"mood": "happy", "text": "Смотри, у корней старого дуба самые сочные ягоды и свежие листья!"},
				{"mood": "wink", "text": "Забирай свою долю — вместе собирать куда приятнее."},
			],
		},
		"share_items": [
			{"id": "berry", "count": 2, "min_trust": 1},
			{"id": "health_potion", "count": 1, "min_trust": 2},
		],
		"topics": [
			{"id": "forest_news", "label": "Как дела в дубраве?", "reply": [{"mood": "happy", "text": "Сегодня корни спокойны, а у пруда распустились свежие ростки."}]},
			{"id": "herb_tips", "label": "Где искать свежие травы?", "reply": [{"mood": "wink", "text": "Загляни к восточным просекам Тихой дубравы — там травы всегда гуще всего."}]},
			{"id": "thanks", "label": "Спасибо за помощь, Сильвия", "reply": [{"mood": "shy", "text": "Всегда рада помочь другу леса. Береги себя на тропах!"}]},
		],
		"hit_react": [
			{"mood": "surprised", "text": "Ах!.. Зачем ты замахнулся на меня? Я же не враг тебе..."},
			{"mood": "shy", "text": "Я лучше отойду вглубь дубравы. Приходи завтра, когда остынешь."},
		],
		"offended_chat": [
			{"mood": "serious", "text": "Мне всё ещё не по себе после твоего удара. Поговорим завтра."},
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
				{"mood": "wink", "text": "А после боя не забудь пройтись охотничьим ножом — шкуру Борис с руками оторвёт, а мясо пойдёт на рагу!"},
			],
			[
				{"mood": "curious", "text": "Слушай, у тебя в Осколье правда варят рагу охотника у травницы Анны?"},
				{"mood": "shy", "text": "Не то чтобы я напрашивалась в гости... просто в лесу на одном вяленом мясе скучновато."},
				{"mood": "happy", "text": "Ладно, добудем трофеи — и посмотрим, кто лучший охотник!"},
			],
			[
				{"mood": "surprised", "text": "Ого, ты уже уверенно держишь клинок! Даже шаг стал тише."},
				{"mood": "neutral", "text": "Если пойдёшь дальше на восток, за Пепельный перевал в пустоши — берегись ползунов, их панцирь крепче железа."},
				{"mood": "wink", "text": "Держи ухо востро, напарник!"},
			],
		],
		"lore_chat": [
			{"mood": "serious", "text": "Раньше в этих лесах охотились и люди, и зверолюды — мы держали границу вместе."},
			{"mood": "alert", "text": "Потом грянул обвал в северной шахте, а с востока потянуло пеплом — часть зверей сошла с ума. Моя стая ушла далеко на запад."},
			{"mood": "shy", "text": "Я осталась сторожить тропу, чтобы тьма не прорвалась к деревне. Одному в лесу тоскливо, если честно..."},
			{"mood": "happy", "text": "Хорошо, что ты здесь, Антонио. С тобой эти угодья снова кажутся живыми!"},
		],
		"gift_react": [
			{"mood": "surprised", "text": "Ух ты! Настоящая добыча охотника — и прямо мне?"},
			{"mood": "happy", "text": "Ха! Вот это дело! Спасибо — настоящая добыча охотника всегда в цене!"},
			{"mood": "shy", "text": "Только не говори никому, что я так обрадовалась, ладно?"},
		],
		"blessing_chat": [
			{"mood": "neutral", "text": "Садись на минуту к моему привалу, переведи дух и проверь ремни."},
			{"mood": "wink", "text": "Держи пару лучших кусков с охоты — пригодится для сытного рагу!"},
		],
		"house_zone": "luna_house",
		"house_cell": Vector2i(8, 5),
		"outdoors_hours": [6, 21],
		"home_chats": [
			[
				{"mood": "curious", "text": "Ночью проверяю ремни, точу клинок и разбираю трофеи с охоты."},
				{"mood": "wink", "text": "Завтра с рассветом снова выйду на тропу гончих — присоединяйся!"},
			],
		],
		"activity": {
			"title": "Осмотреть следы гончих с Луной",
			"desc": "Совместная разведка тропы (+1 кожа, Луна пройдёт рядом, 1 раз в день)",
			"min_trust": 1,
			"rewards": [{"item": "leather", "count": 1}],
			"follow": true,
			"fact": "выслеживали гончих по свежим следам",
			"chat": [
				{"mood": "alert", "text": "Видишь примятый мох? Стая проходила здесь совсем недавно."},
				{"mood": "wink", "text": "Пройдусь немного рядом, прикрою фланги. И держи целую шкуру с тропы!"},
			],
		},
		"share_items": [
			{"id": "leather", "count": 1, "min_trust": 1},
			{"id": "stew_hunter", "count": 1, "min_trust": 3},
		],
		"topics": [
			{"id": "trails", "label": "Что нового на тропах?", "reply": [{"mood": "alert", "text": "Теневые гончие жмутся к востоку угодий — держись настороже."}]},
			{"id": "dodge_tip", "label": "Как уйти от рывка гончей?", "reply": [{"mood": "serious", "text": "Как только видишь присед — рывок вбок! Не принимай удар в лоб."}]},
			{"id": "good_hunt", "label": "Удачной охоты, Луна!", "reply": [{"mood": "happy", "text": "И тебе крепкой руки, напарник! Вместе мы угодья удержим."}]},
		],
		"hit_react": [
			{"mood": "alert", "text": "Эй! Ты что творишь?! Убери клинок, пока я не ответила!"},
			{"mood": "serious", "text": "Ухожу к привалу. Остынь и приходи завтра, если хочешь говорить по-человечески."},
		],
		"offended_chat": [
			{"mood": "serious", "text": "Не подходи сегодня с мечом наперевес. Поговорим завтра."},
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
				{"mood": "shy", "text": "Извини, я опять засмотрелась на тёплый отблеск твоего фонаря... Мотыльков всегда тянет к свету."},
				{"mood": "wink", "text": "Если найдёшь в шахте редкие кристаллы или смолу — покажи мне, ладно?"},
			],
			[
				{"mood": "surprised", "text": "Ты добирался до глубинных ярусов шахты? Там, говорят, даже факелы горят холодным огнём."},
				{"mood": "serious", "text": "Береги себя там, путник. Без света и зелий в глубины лучше не спускаться."},
				{"mood": "neutral", "text": "Я всегда буду ждать твоих рассказов здесь, под сумеречной кроной."},
			],
		],
		"lore_chat": [
			{"mood": "serious", "text": "За восточной границей этой рощи лежит Перевал Бездны. Там воздух тяжёлый, как перед грозой."},
			{"mood": "neutral", "text": "Ещё до обвала твой отец оставил мне страницу из дневника о Свете Печати. Он верил, что даже если тьма прорвётся, её можно будет остановить."},
			{"mood": "shy", "text": "Я берегу эти записи... и очень рада, что встретила тебя. У тебя те же добрые глаза."},
			{"mood": "wink", "text": "Когда будешь готов идти к Разлому — приходи за моим благословением. Свет проведёт тебя сквозь тьму."},
		],
		"gift_react": [
			{"mood": "surprised", "text": "Ох! Какой чудесный дар — это правда для меня?"},
			{"mood": "shy", "text": "Благодарю тебя... Я сохраню его на своём столе в роще."},
			{"mood": "happy", "text": "В роще сразу стало чуточку светлее!"},
		],
		"blessing_chat": [
			{"mood": "wink", "text": "Пусть пыльца сумеречного света укроет твои раны и осветит дорогу."},
			{"mood": "happy", "text": "Возьми ещё пару смоляных факелов — пригодятся в тёмных штреках!"},
		],
		"house_zone": "aurelia_house",
		"house_cell": Vector2i(8, 5),
		"outdoors_hours": [18, 7],
		"home_chats": [
			[
				{"mood": "neutral", "text": "Днём в домике тихо — я переписываю заметки о Свете Печати и сортирую кристаллы."},
				{"mood": "wink", "text": "С наступлением сумерек снова выйду в рощу, когда кристаллы начнут петь."},
			],
		],
		"activity": {
			"title": "Разобрать записи о кристаллах с Аурелией",
			"desc": "Изучить отсветы Печати (+1 кристалл, 1 раз в день)",
			"min_trust": 2,
			"rewards": [{"item": "crystal", "count": 1}],
			"follow": false,
			"fact": "изучали записи о кристаллах и Печати",
			"chat": [
				{"mood": "neutral", "text": "Смотри, как эта грань ловит свет — так древние проверяли прочность Печати."},
				{"mood": "happy", "text": "Возьми этот чистый кристалл себе, тебе он в деле нужнее."},
			],
		},
		"share_items": [
			{"id": "torch_resin", "count": 2, "min_trust": 1},
			{"id": "elixir_deepsight", "count": 1, "min_trust": 3},
		],
		"topics": [
			{"id": "crystals", "label": "Как ведут себя кристаллы?", "reply": [{"mood": "neutral", "text": "Ровный свет — добрый знак. Значит, отголоски Разлома сегодня тише."}]},
			{"id": "depths_tip", "label": "Что взять в тёмные глубины?", "reply": [{"mood": "serious", "text": "Смоляные факелы, запас зелий и холодную голову — в темноте легко сбиться."}]},
			{"id": "thanks_light", "label": "Спасибо за свет, Аурелия", "reply": [{"mood": "shy", "text": "Мне радостно делиться светом с тем, кто несёт его дальше."}]},
		],
		"hit_react": [
			{"mood": "surprised", "text": "Ох... Мой свет погас от испуга! Зачем ты ударил меня?"},
			{"mood": "serious", "text": "Я уйду к своему дереву в роще. Пожалуйста, приходи завтра с миром."},
		],
		"offended_chat": [
			{"mood": "serious", "text": "Крылья ещё дрожат... Давай поговорим завтра."},
		],
	},
}


static func mood_label(mood: String) -> String:
	match mood:
		"happy": return "Радостна"
		"shy": return "Смущена"
		"serious": return "Сосредоточена"
		"alert": return "Настороже"
		"wink": return "В хорошем духе"
		"surprised": return "Удивлена"
		"curious": return "Заинтересована"
		_: return "Спокойна"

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
