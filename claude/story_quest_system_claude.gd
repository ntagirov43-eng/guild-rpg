class_name StoryQuestSystem
extends Node
## Система СЮЖЕТНЫХ заданий: десять заданий идут строго по цепочке.
##
## ПОДКЛЮЧЕНИЕ
##   Project Settings -> Globals -> Autoload: путь к этому файлу, имя узла - StoryQuests.
##   Имя автозагрузки (StoryQuests) НЕ совпадает с class_name (StoryQuestSystem):
##   из других скриптов вызывай StoryQuests.start_quest("story_01"), а StoryQuestSystem
##   используй только как тип: var sq: StoryQuestSystem = StoryQuests.
##   Внутри этого файла имя StoryQuests в коде не используется.
##   Автозагрузку ставь НИЖЕ Inventory.
##
## МОДЕЛЬ ДАННЫХ
##   задание = {id, title, rank, giver, description, steps, reward}
##   шаг     = {conditions: Array, turn_in_npc: String, turn_in: bool}
##   условие = {"kind": "item", "item": id, "count": n, "consume": bool}
##           | {"kind": "kill", "monster": id, "count": n}
##           | {"kind": "talk", "npc": id}
##   reward  = {gold, xp, guild_points, items: {id: count}}
##
##   Сценарий, части 1–3 (2026-12-08): к линейной цепочке story_01..10
##   добавлены story_11..16 (та же цепочка, после story_10, ранг S)
##   и параллельные квесты из ExpandedQuestsData (job_*/leg_*/sq_*):
##   они живут в _side, выдаются дателями при разговоре, но активное
##   задание по-прежнему ОДНО на всю систему (сюжетное или побочное).
##   У параллельных квестов в словаре есть ключ "category"
##   (job/legend/side); у story_01..10 его нет — category по умолчанию "story".
##
## ПРАВИЛА
##   * Активно только одно задание. Следующее открывается после сдачи предыдущего
##     И при достаточном ранге героя (его сообщает игра через set_guild_rank).
##   * item считается по наличию (Inventory.get_count); consume = true - предмет
##     забирается при сдаче шага. kill и talk засчитываются только в активном
##     задании и только в текущем шаге.
##   * Шаг, в котором есть предметы на сдачу (consume), закрывается вызовом
##     try_turn_in() у turn_in_npc (по умолчанию - giver). Остальные шаги (только
##     убийства, разговоры или "по наличию") закрываются сами, как только выполнены
##     все условия. Закрытие последнего шага = задание сдано.
##   * Награда: предметы выдаются здесь (Inventory.add_item), а gold / xp /
##     guild_points уходят ОДНИМ сигналом rewards_granted - очки гильдии игра
##     применяет сама и потом сообщает новый ранг через set_guild_rank().

# ---------------------------------------------------------------------------
# Сигналы
# ---------------------------------------------------------------------------

## Задание стало доступным: предыдущее сдано и ранга героя достаточно.
signal quest_unlocked(quest_id: String)
## Игрок взял задание.
signal quest_started(quest_id: String)
## Изменился прогресс активного задания: убийство, разговор, предметы или смена шага.
signal progress_changed(quest_id: String)
## Задание сдано. reward - полная награда (включая items) для показа в интерфейсе.
signal quest_completed(quest_id: String, reward: Dictionary)
## Награда для применения игрой: только gold, xp и guild_points
## (предметы-награды система уже выдала в Inventory).
signal rewards_granted(reward: Dictionary)

# ---------------------------------------------------------------------------
# Константы
# ---------------------------------------------------------------------------

## Ранги гильдии по возрастанию.
const RANKS := ["F", "E", "D", "C", "B", "A", "S"]
## Версия формата сохранения.
const SAVE_VERSION := 1

## Названия монстров для строк прогресса.
const MONSTER_NAMES := {
    "shadow_hound": "Теневая гончая",
    "ash_crawler": "Пепельный ползун",
    "gloam_stalker": "Сумеречный сталкер",
    "crystal_golem": "Кристальный голем",
    "dread_miner": "Жуткий шахтёр",
    "abyss_reaver": "Жнец Бездны",
}

## Названия предметов для строк прогресса.
const ITEM_NAMES := {
    "wood": "Дерево",
    "stone": "Камень",
    "ore": "Руда",
    "herb": "Трава",
    "berry": "Ягоды",
    "crystal": "Кристалл",
    "gold_ore": "Золотая руда",
    "leather": "Кожа",
    "wooden_sword": "Деревянный меч",
    "iron_sword": "Железный меч",
    "hunter_bow": "Охотничий лук",
    "steel_axe": "Стальной топор",
    "leather_cap": "Кожаная шапка",
    "iron_helmet": "Железный шлем",
    "steel_helmet": "Стальной шлем",
    "leather_vest": "Кожаный жилет",
    "chainmail": "Кольчуга",
    "steel_plate": "Стальные латы",
    "wooden_shield": "Деревянный щит",
    "iron_shield": "Железный щит",
    "tower_shield": "Башенный щит",
    "skinning_knife": "Охотничий нож",
    "hound_meat": "Мясо гончей",
    "hound_fang": "Клык гончей",
    "crawler_gland": "Железа ползуна",
    "stalker_claw": "Коготь сталкера",
    "golem_core": "Ядро голема",
    "miner_lamp": "Лампа шахтёра",
    "reaper_essence": "Сущность Жнеца",
    # Предметы из сценария (части 1–3): шаги и награды job/leg/sq/story_11..16.
    "torch_resin": "Смоляной факел",
    "lantern_miner": "Шахтёрский фонарь",
    "jelly_crawler": "Ягодное желе",
    "stew_hunter": "Рагу охотника",
    "pickaxe_iron": "Железная кирка",
    "pickaxe_steel": "Стальная кирка",
    "sickle": "Серп",
    "elixir_deepsight": "Эликсир глубинного зрения",
    "elixir_abyss": "Эликсир Бездны",
    "health_potion": "Зелье лечения",
    "greater_potion": "Большое зелье",
    "potion_hp_greater": "Большое зелье лечения",
    "battle_elixir": "Боевой эликсир",
    "upgrade_blade_fang": "Клыкастое лезвие",
    "upgrade_handle": "Усиленная рукоять",
    "upgrade_armor_golem": "Големовая вставка",
    "upgrade_blade_abyss": "Лезвие Бездны",
    "lockpick_stalker": "Отмычка сталкера",
    "obsidian_blade": "Обсидиановый клинок",
    "obsidian_plate": "Обсидиановый доспех",
}

## Имена NPC в именительном падеже ("Сдать: Эдвард").
const NPC_NAMES := {
    "edward": "Эдвард",
    "marta": "Марта",
    "tom": "Том",
    "elder": "Фёдор",
    "oleg": "Олег",
    "anna": "Анна",
    "boris": "Борис",
    # Новые NPC сценария (части 1–3) и лесные девы.
    "mira": "Мира",
    "torin": "Торин",
    "elara": "Элара",
    "kain": "Каин",
    "garrick": "Гаррик",
    "lyra": "Лира",
    "veyra": "Вейра",
    "sylvia": "Сильвия",
    "luna": "Луна",
    "aurelia": "Аурелия",
}

## Имена NPC в творительном падеже ("Поговорить с Эдвардом").
const NPC_NAMES_WITH := {
    "edward": "Эдвардом",
    "marta": "Мартой",
    "tom": "Томом",
    "elder": "Фёдором",
    "oleg": "Олегом",
    "anna": "Анной",
    "boris": "Борисом",
    "mira": "Мирой",
    "torin": "Торином",
    "elara": "Эларой",
    "kain": "Каином",
    "garrick": "Гарриком",
    "lyra": "Лирой",
    "veyra": "Вейрой",
    "sylvia": "Сильвией",
    "luna": "Луной",
    "aurelia": "Аурелией",
}

## Диалоги сюжетных заданий: quest_id -> фаза ("intro" / "turn_in") -> список реплик.
const DIALOGUES: Dictionary[String, Dictionary] = {
    "story_01": {
        "intro": [
            {"speaker": "elder", "text": "Антонио?.. Глазам не верю. Я писал тебе, но не надеялся, что приедешь. Я — Фёдор, староста Осколья, друг твоего отца."},
            {"speaker": "hero", "text": "Ваше письмо застало меня у егеря. Вы писали, что дом отца цел... и что книга светится."},
            {"speaker": "elder", "text": "Десять лет я хранил ключи от дома Марко. А месяц назад запечатанная книга в нём впервые за десять лет начала светиться. Она ждала тебя, сын хранителя."},
            {"speaker": "elder", "text": "Осмотри дом: верстак, алхимия и книга — всё отцовское. Но сначала запасись: в лесу возьми дерево и ягоды, а у Тома купи охотничий нож — егерь учил тебя освежеванию не зря."},
            {"speaker": "elder", "text": "И держи топор отца — он давно ждал твою руку. Без него дерево в лесу не взять."},
        ],
        "turn_in": [
            {"speaker": "elder", "text": "Вот и снаряжение. Нож береги: в наших краях туша зверя — это кожа, мясо и ответы."},
            {"speaker": "hero", "text": "Дом... всё как в детстве. А книга и правда светится, староста."},
            {"speaker": "elder", "text": "Тогда ступай к Эдварду в гильдию. Он ждал этого дня дольше всех."},
        ],
    },
    "story_02": {
        "intro": [
            {"speaker": "edward", "text": "Так ты — сын Марко. Я Эдвард, глава гильдии. Твой отец был последним хранителем знаков Печати... и моим другом."},
            {"speaker": "hero", "text": "Староста сказал: вы запечатали восточный штрек. По приказу отца?"},
            {"speaker": "edward", "text": "По его приказу. И десять лет я молчал об этом. Но сначала — дело: теневые гончие жмутся к деревне. Убей четырёх в охотничьих угодьях и принеси кожу и мясо — гильдия должна знать, чем живёт стая."},
        ],
        "turn_in": [
            {"speaker": "edward", "text": "Кожа пахнет пеплом... Значит, Разлом всё ещё дышит. Слушай: книга твоего отца открыла первую страницу. Искра Печати — теперь твоя."},
            {"speaker": "hero", "text": "Тепло в ладони... Это магия Печати?"},
            {"speaker": "edward", "text": "Она самая. Поставь Искру в слот у книги дома — клавиши 1, 2 и 3 творят заклинания. А теперь ступай к Марте: у неё вести из шахты."},
        ],
    },
    "story_03": {
        "intro": [
            {"speaker": "marta", "text": "Антонио, милый, ты как раз вовремя. Пепельные ползуны совсем обнаглели — перебей троих, чтобы караваны ходили спокойно."},
            {"speaker": "marta", "text": "А потом — в шахту, через северные леса. Породу там спрессовало так, что без кирки не пройти: пробей первый слой камня и принеси мне камень и руду на пробу."},
        ],
        "turn_in": [
            {"speaker": "tom", "text": "Шахта, говоришь? Я там бывал... до обвала. Порода и правда как спёкшаяся. Дальше будет только глубже, парень."},
            {"speaker": "hero", "text": "Марта передала мне меч. Сказала — с вашего совета."},
            {"speaker": "tom", "text": "Тогда слушай: держись света и не верь тишине на глубине. И книга твоя открыла Свет Печати — в шахте он тебе пригодится."},
        ],
    },
    "story_04": {
        "intro": [
            {"speaker": "edward", "text": "Сумеречные сталкеры вышли из Сумеречной рощи. Пятерых нужно остановить, пока они не задрали дозорных."},
            {"speaker": "edward", "text": "Принеси кожу и когти — по ним пойму, не тронул ли зверей Разлом. И кристаллы: обереги гильдии гаснут без них."},
        ],
        "turn_in": [
            {"speaker": "edward", "text": "Когти почернели от пепла. Разлом тянется всё дальше, Антонио."},
            {"speaker": "hero", "text": "Мы дойдём до его сердца, Эдвард. Обещаю."},
        ],
    },
    "story_05": {
        "intro": [
            {"speaker": "oleg", "text": "В шахте ожили кристальные големы, парень. Я сам когда-то рубил там породу... Троих уложи — и дорога в глубины откроется."},
            {"speaker": "oleg", "text": "Спустись на второй уровень и пробей камень покрепче: там уже железной киркой работать. Принеси кристаллы и руду — посмотрю, что тянет их вниз."},
        ],
        "turn_in": [
            {"speaker": "oleg", "text": "Видишь, как кристаллы тянутся вниз, будто корни? Что-то держит их там, на глубине."},
            {"speaker": "hero", "text": "Якорь Печати... Отец писал о нём в книге."},
            {"speaker": "oleg", "text": "Тогда дорога тебе дальше вниз. К Тому зайди — он про бригаду расскажет. Всё расскажет."},
        ],
    },
    "story_06": {
        "intro": [
            {"speaker": "tom", "text": "Сядь, Антонио. Пришла пора... Жуткие шахтёры в глубинах — это не чудища. Это бригада твоего отца. Мои товарищи."},
            {"speaker": "hero", "text": "Что?! Они... живы?"},
            {"speaker": "tom", "text": "Тела ходят, а люди ушли десять лет назад. Я выжил один: ожоги да сломанная нога — потому и сменил кирку на верстак. Освободи их, парень. И принеси их лампы: похороню по-людски."},
        ],
        "turn_in": [
            {"speaker": "edward", "text": "Ты упокоил бригаду Марко... Он гордился бы тобой. А книга открыла Дугу жара — огонь твоего отца."},
            {"speaker": "hero", "text": "Они звали его по имени, Эдвард. До самого конца."},
            {"speaker": "edward", "text": "Тогда доведи его дело до конца."},
        ],
    },
    "story_07": {
        "intro": [
            {"speaker": "anna", "text": "Ты идёшь в Базальтовые разломы, Антонио. Тамошние шахтёры бьют без устали — пятерых придётся упокоить."},
            {"speaker": "anna", "text": "Собери мне травы, кристаллы и золотую руду: сварю зелья для тех, кто пойдёт за тобой. А потом зайди к Фёдору — он что-то нашёл в бумагах отца."},
        ],
        "turn_in": [
            {"speaker": "elder", "text": "Вот письмо Марко, за день до обвала: «Якорь держит руду. Золото на дне — его осколки». Ты понял, сынок?"},
            {"speaker": "hero", "text": "Золотая руда на Золотом дне — осколки якоря Печати. Я иду туда, староста."},
        ],
    },
    "story_08": {
        "intro": [
            {"speaker": "edward", "text": "Пятый уровень. Золотое дно. Там подземный якорь Кристальной Печати — то, что твой отец охранял ценой жизни."},
            {"speaker": "edward", "text": "Упокой пятерых шахтёров у якоря и принеси золотую руду — осколки якоря. Осмотри его сам: книга отзовётся."},
        ],
        "turn_in": [
            {"speaker": "edward", "text": "Книга открыла последнюю страницу — Эгиду Печати. Остался сам Разлом, Антонио."},
            {"speaker": "hero", "text": "Жнец ждёт на арене. Я чувствую его сквозь камень."},
            {"speaker": "edward", "text": "Тогда готовься. Марта соберёт тебе припасы."},
        ],
    },
    "story_09": {
        "intro": [
            {"speaker": "marta", "text": "У Разлома стоят двое Жнецов-стражей, милый. Гильдия не пустит тебя к главному, пока они на посту."},
            {"speaker": "marta", "text": "Принеси золотую руду и кристаллы — Олег выкует тебе щит, с которым и в Бездну не страшно заглянуть."},
        ],
        "turn_in": [
            {"speaker": "oleg", "text": "Держи щит, Антонио. Ковал его, как для Марко когда-то. Не подведи старика."},
            {"speaker": "hero", "text": "Спасибо, Олег. За всё."},
        ],
    },
    "story_10": {
        "intro": [
            {"speaker": "edward", "text": "Жнец Бездны держит Разлом открытым. Но убить его — мало, Антонио."},
            {"speaker": "edward", "text": "Его сущность нужно вложить в якорь на Золотом дне. Тогда Разлом закроется... а магия Печати угаснет. И книга твоего отца закроется навсегда."},
            {"speaker": "hero", "text": "Отец знал цену. Я готов заплатить её."},
        ],
        "turn_in": [
            {"speaker": "edward", "text": "Разлом закрыт. Впервые за десять лет над Оскольем — тихое небо."},
            {"speaker": "tom", "text": "Бригада спит спокойно, Антонио. И Марко — тоже."},
            {"speaker": "elder", "text": "Книга закрылась, но дом твой — вот он, и деревня жива. Это и есть наследие хранителя."},
            {"speaker": "hero", "text": "Спасибо вам всем. Осколье — мой дом."},
        ],
    },
    # АКТ II–III (сценарий Gemini, части 1–3). Тексты — из ExpandedQuestsData:
    # intro говорит датель, turn_in — последний собеседник шага сдачи.
    "story_11": {
        "intro": [
            {"speaker": "edward", "text": "Разлом затянулся, Антонио, но дозорные видели сигнальный дым за перевалом. Пройди на Выжженный кряж и узнай, кто подаёт знак."},
        ],
        "turn_in": [
            {"speaker": "garrick", "text": "Хар-ха! Так ты и есть тот парень из Осколья?! Я Гаррик. Проход чист — беги в Кристальные шпили к учёной Лире!"},
        ],
    },
    "story_12": {
        "intro": [
            {"speaker": "garrick", "text": "Без пульса Печати големы в Шпилях обезумели, а Лира от камней не отходит. Помоги ей успокоить этих каменных увальней."},
        ],
        "turn_in": [
            {"speaker": "lyra", "text": "Ты знаешь мою сестру Аурелию?! Она жива?! Спасибо, Антонио… Проход к Краю Печати открыт — там тебя ждёт Архивариус Вейра."},
        ],
    },
    "story_13": {
        "intro": [
            {"speaker": "lyra", "text": "Принеси Вейре в Край Печати чистых кристаллов и глубинного золота, чтобы зажечь чаши Архива и прочесть скрижали."},
        ],
        "turn_in": [
            {"speaker": "veyra", "text": "Ты похож на Марко. Печать была плотиной, пока народы снова не научатся беречь границу вместе. Последняя запись твоего отца: «Пусть сын не носит чужой груз один»."},
        ],
    },
    "story_14": {
        "intro": [
            {"speaker": "veyra", "text": "Обойди долину — от Тихой дубравы до Каменного Брода. Спроси все народы, готовы ли они обновить Договор Четырёх Корней."},
        ],
        "turn_in": [
            {"speaker": "veyra", "text": "Дриада, волчица, мотылёк, гном и староста дали слово. Круг замкнулся — осталось очистить зал от последних стражей Разлома."},
        ],
    },
    "story_15": {
        "intro": [
            {"speaker": "veyra", "text": "Твоя книга заклинаний молчит, но с тобой опыт всех битв. Очисти Край Печати, Антонио — поставь точку в десятилетней зиме."},
        ],
        "turn_in": [
            {"speaker": "edward", "text": "Восточный тракт открыт. Я десять лет боялся смотреть тебе в глаза… но сегодня Марко гордился бы тобой."},
        ],
    },
    "story_16": {
        "intro": [
            {"speaker": "edward", "text": "Главная Гильдия Златоврата признала Осколье форпостом Нового Договора. Собери подписи друзей в грамоту и возвращайся."},
        ],
        "turn_in": [
            {"speaker": "edward", "text": "Грамота подписана. Караваны пойдут от Златоврата до Края Печати. Спасибо за всё, Антонио — дорога в большой мир открыта."},
        ],
    },
}

# ---------------------------------------------------------------------------
# Состояние
# ---------------------------------------------------------------------------

var _quests: Array[Dictionary] = []   # все задания цепочки по порядку
var _index_by_id: Dictionary = {}     # id задания -> индекс в _quests
var _completed: Dictionary = {}       # id сданных заданий (множество)
var _side: Array[Dictionary] = []     # параллельные квесты job/leg/sq (ExpandedQuestsData)
var _side_index_by_id: Dictionary = {} # id побочного задания -> индекс в _side
var _side_completed: Dictionary = {}  # id сданных побочных заданий (множество)
var _announced: Dictionary = {}       # id заданий, для которых quest_unlocked уже послан
var _active_id: String = ""           # активное задание ("" - нет)
var _step_index: int = 0              # текущий шаг активного задания
var _progress: Array[int] = []        # по условиям текущего шага: убийства / 0 или 1 для разговора
var _rank_index: int = 0              # ранг героя (индекс в RANKS), по умолчанию F
var _pending_items: Dictionary = {}   # предметы-награды, которые не удалось выдать сразу
var _lock: int = 0                    # >0: инвентарь меняем мы сами, его сигнал игнорируем
var _last_signature: String = ""      # снимок "предметного" прогресса текущего шага

# ---------------------------------------------------------------------------
# Жизненный цикл
# ---------------------------------------------------------------------------

func _init() -> void:
    _build_quests()


func _ready() -> void:
    if not Inventory.inventory_changed.is_connected(_on_inventory_changed):
        Inventory.inventory_changed.connect(_on_inventory_changed)
    # Пульт событий Events: свой кусок сейва кладём по запросу координатора Saves.
    Events.save_collect.connect(_on_save_collect)
    # Объявляем доступное задание чуть позже, когда сцены уже подписались на сигналы.
    call_deferred("_refresh_unlocks")


## Подписка на пульт: секция «story» в общем сейве (собирает Saves).
func _on_save_collect(data: Dictionary) -> void:
    data["story"] = save_data()

# ---------------------------------------------------------------------------
# Публичный API
# ---------------------------------------------------------------------------

## Игра сообщает текущий ранг героя: "F", "E", "D", "C", "B", "A" или "S".
## Можно вызывать в любой момент и сколько угодно раз.
func set_guild_rank(rank_name: String) -> void:
    var idx: int = RANKS.find(rank_name.strip_edges().to_upper())
    if idx < 0:
        push_warning("[StoryQuests] Неизвестный ранг гильдии: «%s»" % rank_name)
        return
    _rank_index = idx
    _refresh_unlocks()


## Открытые, но ещё не начатые задания (копии данных). Цепочка линейна,
## поэтому сюжетных в списке не больше одного; побочные (job/leg/sq)
## добавляются все доступные по рангу — их выдаёт датель при разговоре.
func get_available_quests() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for q in _quests:
        if _is_available(q["id"]):
            result.append(q.duplicate(true))
    for q in _side:
        if _is_available(q["id"]):
            result.append(q.duplicate(true))
    return result


## Взять задание. false - задание неизвестно, ещё закрыто, уже сдано
## либо уже идёт другое сюжетное задание.
func start_quest(quest_id: String) -> bool:
    if _active_id != "" or not _is_available(quest_id):
        return false
    _active_id = quest_id
    _step_index = 0
    _announced[quest_id] = true
    _reset_progress()
    quest_started.emit(quest_id)
    _try_auto_advance()
    return true


## Игра зовёт при убийстве монстра. Засчитывается только в активном задании
## и только в текущем шаге.
func notify_monster_killed(monster_id: String) -> void:
    var step := _current_step()
    if step.is_empty():
        return
    var conds: Array = step["conditions"]
    var changed := false
    for i in conds.size():
        var c: Dictionary = conds[i]
        if c["kind"] == "kill" and c["monster"] == monster_id and _progress[i] < int(c["count"]):
            _progress[i] += 1
            changed = true
    if changed:
        progress_changed.emit(_active_id)
        _try_auto_advance()


## Игра зовёт, когда игрок заговорил с NPC. Засчитывается только в активном
## задании и только в текущем шаге.
func notify_talked_to(npc_id: String) -> void:
    var step := _current_step()
    if step.is_empty():
        return
    var conds: Array = step["conditions"]
    var changed := false
    for i in conds.size():
        var c: Dictionary = conds[i]
        if c["kind"] == "talk" and c["npc"] == npc_id and _progress[i] < 1:
            _progress[i] = 1
            changed = true
    if changed:
        progress_changed.emit(_active_id)
        _try_auto_advance()


## Можно ли прямо сейчас сдать задание: оно активно, текущий шаг требует сдачи
## предметов и все его условия выполнены. У какого NPC сдавать - get_turn_in_npc().
func can_turn_in(quest_id: String) -> bool:
    if quest_id == "" or quest_id != _active_id:
        return false
    var step := _current_step()
    if step.is_empty() or not step["turn_in"]:
        return false
    return _is_step_complete(step)


## Сдать текущий шаг у NPC. Работает только у turn_in_npc этого шага. Забирает
## предметы с consume = true; после последнего шага выдаёт награду.
func try_turn_in(quest_id: String, npc_id: String) -> bool:
    if not can_turn_in(quest_id):
        return false
    var step := _current_step()
    if npc_id != str(step["turn_in_npc"]):
        return false
    if not _take_items(_consume_totals(step)):
        return false
    _finish_current_step()
    _try_auto_advance()
    _retry_pending_items()
    return true


## Русские строки прогресса по текущему шагу (по строке на условие), например:
## "Теневая гончая: 2/4". Для шага со сдачей в конце добавляется строка "Сдать: ...".
## Для сданного задания - "Задание выполнено"; для ещё не начатого - требования
## первого шага.
func get_progress_text(quest_id: String) -> String:
    var q := _quest_by_id(quest_id)
    if q.is_empty():
        return ""
    if _completed.has(quest_id) or _side_completed.has(quest_id):
        return "Задание выполнено"
    var step: Dictionary
    var prog: Array = []
    var is_active := quest_id == _active_id
    if is_active:
        step = _current_step()
        prog = _progress
    else:
        var steps: Array = q["steps"]
        step = steps[0]
        var first_conds: Array = step["conditions"]
        prog.resize(first_conds.size())
        prog.fill(0)
    if step.is_empty():
        return ""
    var lines := _step_lines(step, prog)
    if step["turn_in"]:
        var who := _npc_name(str(step["turn_in_npc"]))
        if is_active and _is_step_complete(step):
            lines.append("Всё готово - сдать: %s" % who)
        else:
            lines.append("Сдать: %s" % who)
    return "\n".join(lines)


## Возвращает копию реплик задания для фазы "intro" или "turn_in".
## Если задания или фазы нет — пустой массив.
func get_dialogue(quest_id: String, phase: String) -> Array:
    var quest_dialogues: Dictionary = DIALOGUES.get(quest_id, {})
    var lines: Array = quest_dialogues.get(phase, [])
    # Глубокая копия: изменения результата не затрагивают константу
    return lines.duplicate(true)

# ---------------------------------------------------------------------------
# Дополнительные методы (удобны для интерфейса и сохранений)
# ---------------------------------------------------------------------------

## Копия данных задания (пустой словарь, если такого id нет).
## Ищет и в сюжетной цепочке, и в побочных квестах.
func get_quest(quest_id: String) -> Dictionary:
    var q := _quest_by_id(quest_id)
    if q.is_empty():
        return {}
    return q.duplicate(true)


## id активного сюжетного задания ("" - нет).
func get_active_quest_id() -> String:
    return _active_id


## Сдано ли задание (сюжетное или побочное).
func is_completed(quest_id: String) -> bool:
    return _completed.has(quest_id) or _side_completed.has(quest_id)


## id всех сданных заданий: сначала цепочка по порядку, потом побочные
## в порядке таблицы ExpandedQuestsData.
func get_completed_ids() -> Array[String]:
    var ids: Array[String] = []
    for q in _quests:
        if _completed.has(q["id"]):
            ids.append(q["id"])
    for q in _side:
        if _side_completed.has(q["id"]):
            ids.append(q["id"])
    return ids


## У какого NPC сдавать текущий шаг ("" - сдача не нужна, шаг закроется сам).
func get_turn_in_npc(quest_id: String) -> String:
    if quest_id != _active_id:
        return ""
    var step := _current_step()
    if step.is_empty() or not step["turn_in"]:
        return ""
    return str(step["turn_in_npc"])


## Номер текущего шага: {"step": номер с единицы, "steps": всего шагов}.
## Для сданного задания "step" равен числу шагов, для ещё не начатого - 0.
func get_step_info(quest_id: String) -> Dictionary:
    var q := _quest_by_id(quest_id)
    if q.is_empty():
        return {}
    var steps: Array = q["steps"]
    var current := 0
    if quest_id == _active_id:
        current = _step_index + 1
    elif _completed.has(quest_id) or _side_completed.has(quest_id):
        current = steps.size()
    return {"step": current, "steps": steps.size()}


## Данные для сохранения (формат согласован с load_data). Ранг не сохраняем:
## его каждый раз сообщает игра через set_guild_rank().
## "completed" — только цепочка (префикс); побочные — отдельным списком
## "side_completed" (множество, порядок не важен). Старые сейвы без ключа
## грузятся: побочные просто считаются несданными.
func save_data() -> Dictionary:
    var done: Array = []
    for q in _quests:
        if _completed.has(q["id"]):
            done.append(q["id"])
    var side_done: Array = []
    for q in _side:
        if _side_completed.has(q["id"]):
            side_done.append(q["id"])
    return {
        "version": SAVE_VERSION,
        "completed": done,
        "side_completed": side_done,
        "unlocked": _announced.keys(),
        "active": _active_id,
        "step": _step_index,
        "progress": _progress.duplicate(),
        "pending_items": _pending_items.duplicate(),
    }


## Загрузка сохранения. Устойчива к битым данным и к JSON (числа могут стать float).
## После загрузки для активного задания посылается progress_changed.
func load_data(d: Dictionary) -> void:
    _reset_state()

    # Сданные - только непрерывный префикс цепочки (защита от битых сохранений).
    var done: Dictionary = {}
    var raw_done: Variant = d.get("completed", [])
    if raw_done is Array:
        for v in raw_done:
            done[str(v)] = true
    for q in _quests:
        var qid: String = q["id"]
        if not done.has(qid):
            break
        _completed[qid] = true

    # Сданные побочные — любое подмножество таблицы (цепочки у них нет).
    var raw_side: Variant = d.get("side_completed", [])
    if raw_side is Array:
        for v in raw_side:
            if _side_index_by_id.has(str(v)):
                _side_completed[str(v)] = true

    # Активным может быть только первое несданное задание цепочки
    # либо несданное побочное задание.
    var active: String = str(d.get("active", ""))
    var active_ok := false
    if active != "" and _index_by_id.has(active) and int(_index_by_id[active]) == _completed.size():
        active_ok = true
    elif active != "" and _side_index_by_id.has(active) and not _side_completed.has(active):
        active_ok = true
    if active_ok:
        _active_id = active
        var steps: Array = _quest_by_id(active)["steps"]
        _step_index = clampi(int(d.get("step", 0)), 0, steps.size() - 1)
        _reset_progress()
        var saved: Variant = d.get("progress", [])
        var conds: Array = _current_step()["conditions"]
        if saved is Array and saved.size() == conds.size():
            for i in conds.size():
                var c: Dictionary = conds[i]
                var limit := 0
                if c["kind"] == "kill":
                    limit = int(c["count"])
                elif c["kind"] == "talk":
                    limit = 1
                _progress[i] = clampi(int(saved[i]), 0, limit)

    # Какие задания уже были объявлены сигналом quest_unlocked.
    var raw_unlocked: Variant = d.get("unlocked", [])
    if raw_unlocked is Array:
        for v in raw_unlocked:
            if _index_by_id.has(str(v)):
                _announced[str(v)] = true
    for done_id: String in _completed:
        _announced[done_id] = true
    if _active_id != "":
        _announced[_active_id] = true

    # Невыданные предметы-награды.
    var raw_pending: Variant = d.get("pending_items", {})
    if raw_pending is Dictionary:
        for k in raw_pending:
            var n := int(raw_pending[k])
            if n > 0:
                _pending_items[str(k)] = n

    _retry_pending_items()
    if _active_id != "":
        progress_changed.emit(_active_id)
    _refresh_unlocks()


## Новая игра: сбросить весь сюжетный прогресс (ранг не трогаем - его задаёт игра).
func reset() -> void:
    _reset_state()
    _refresh_unlocks()

# ---------------------------------------------------------------------------
# Внутренняя логика
# ---------------------------------------------------------------------------

func _reset_state() -> void:
    _completed.clear()
    _side_completed.clear()
    _announced.clear()
    _pending_items.clear()
    _active_id = ""
    _step_index = 0
    _progress.clear()
    _last_signature = ""


## Задание по id: сначала сюжетная цепочка, потом побочные.
## Возвращает ССЫЛКУ на внутреннее хранилище (не копию) — для чтения
## и для _current_step/_complete_active_quest; наружу отдаёт get_quest().
func _quest_by_id(quest_id: String) -> Dictionary:
    if _index_by_id.has(quest_id):
        return _quests[_index_by_id[quest_id]]
    if _side_index_by_id.has(quest_id):
        return _side[_side_index_by_id[quest_id]]
    return {}


## Доступно ли задание. Сюжетная цепочка линейна: следующее доступно,
## когда предыдущее сдано и хватает ранга (story_11 — после story_10).
## Побочные (job/leg/sq) цепочки не имеют: не сдано, не активно, ранга хватает.
func _is_available(quest_id: String) -> bool:
    var idx: int = _index_by_id.get(quest_id, -1)
    if idx >= 0:
        if _completed.has(quest_id) or quest_id == _active_id:
            return false
        if idx > 0 and not _completed.has(_quests[idx - 1]["id"]):
            return false
        return _rank_index >= RANKS.find(_quests[idx]["rank"])
    var sidx: int = _side_index_by_id.get(quest_id, -1)
    if sidx >= 0:
        if _side_completed.has(quest_id) or quest_id == _active_id:
            return false
        return _rank_index >= RANKS.find(_side[sidx]["rank"])
    return false


## Шлёт quest_unlocked, когда очередное задание цепочки стало доступным.
## Открыться может только первое несданное задание; повторно сигнал не шлётся.
func _refresh_unlocks() -> void:
    for i in _quests.size():
        var quest_id: String = _quests[i]["id"]
        if _completed.has(quest_id):
            continue
        if quest_id != _active_id and not _announced.has(quest_id) and _is_available(quest_id):
            _announced[quest_id] = true
            quest_unlocked.emit(quest_id)
        return


## Текущий шаг активного задания (пустой словарь, если активного нет).
func _current_step() -> Dictionary:
    if _active_id == "":
        return {}
    var q := _quest_by_id(_active_id)
    if q.is_empty():
        return {}
    var steps: Array = q["steps"]
    if _step_index < 0 or _step_index >= steps.size():
        return {}
    var step: Dictionary = steps[_step_index]
    return step


## Обнуляет счётчики убийств и разговоров при входе в новый шаг.
func _reset_progress() -> void:
    _progress.clear()
    var step := _current_step()
    if step.is_empty():
        _last_signature = ""
        return
    var conds: Array = step["conditions"]
    _progress.resize(conds.size())
    _progress.fill(0)
    _last_signature = _item_signature()


## Требования по предметам шага: {item_id: {"need": макс. количество "по наличию",
## "take": сколько всего забирается}}. Условия на один предмет объединяются.
func _item_needs(step: Dictionary) -> Dictionary:
    var needs: Dictionary = {}
    for c: Dictionary in step["conditions"]:
        if c["kind"] != "item":
            continue
        var item_id: String = c["item"]
        var amount: int = c["count"]
        var entry: Dictionary = needs.get(item_id, {"need": 0, "take": 0})
        entry["need"] = maxi(int(entry["need"]), amount)
        if c.get("consume", false):
            entry["take"] = int(entry["take"]) + amount
        needs[item_id] = entry
    return needs


## Сколько предметов должно лежать в сумке, чтобы условие считалось выполненным.
func _required_count(entry: Dictionary) -> int:
    return maxi(int(entry["need"]), int(entry["take"]))


## Сколько каких предметов забрать при сдаче шага (только consume = true).
func _consume_totals(step: Dictionary) -> Dictionary:
    var totals: Dictionary = {}
    for c: Dictionary in step["conditions"]:
        if c["kind"] == "item" and c.get("consume", false):
            var item_id: String = c["item"]
            totals[item_id] = int(totals.get(item_id, 0)) + int(c["count"])
    return totals


## Выполнены ли все условия текущего шага активного задания
## (счётчики берутся из _progress, предметы - из Inventory).
func _is_step_complete(step: Dictionary) -> bool:
    var conds: Array = step["conditions"]
    for i in conds.size():
        var c: Dictionary = conds[i]
        if c["kind"] == "kill" and _progress[i] < int(c["count"]):
            return false
        if c["kind"] == "talk" and _progress[i] < 1:
            return false
    var needs := _item_needs(step)
    for item_id: String in needs:
        if Inventory.get_count(item_id) < _required_count(needs[item_id]):
            return false
    return true


## Закрывает шаги, которые не требуют сдачи, пока они выполнены
## (убийства, разговоры, "по наличию"). Закрытие последнего шага сдаёт задание.
func _try_auto_advance() -> void:
    var guard := 0
    while _active_id != "" and guard < 16:
        guard += 1
        var step := _current_step()
        if step.is_empty() or step["turn_in"] or not _is_step_complete(step):
            return
        _finish_current_step()


## Переход к следующему шагу либо сдача задания, если шаг был последним.
func _finish_current_step() -> void:
    var q := _quest_by_id(_active_id)
    var steps: Array = q["steps"]
    if _step_index + 1 < steps.size():
        _step_index += 1
        _reset_progress()
        progress_changed.emit(_active_id)
    else:
        _complete_active_quest()


## Сдача задания: сначала приводим состояние в порядок (слушатели сигналов могут
## сразу вызвать наш API), затем выдаём предметы и шлём сигналы.
func _complete_active_quest() -> void:
    var quest_id := _active_id
    var q := _quest_by_id(quest_id)
    if q.is_empty():
        return
    var reward: Dictionary = q["reward"]

    if _index_by_id.has(quest_id):
        _completed[quest_id] = true
    else:
        _side_completed[quest_id] = true
    _active_id = ""
    _step_index = 0
    _progress.clear()
    _last_signature = ""

    var items: Dictionary = reward["items"]
    _grant_items(items)

    quest_completed.emit(quest_id, reward.duplicate(true))
    # Золото, опыт и очки гильдии - одним сигналом; применяет их игра.
    rewards_granted.emit({
        "gold": reward["gold"],
        "xp": reward["xp"],
        "guild_points": reward["guild_points"],
    })
    # Если ранга уже хватает, следующее задание объявляется прямо сейчас.
    _refresh_unlocks()


## Забирает предметы из инвентаря по принципу "всё или ничего":
## при сбое возвращает то, что уже успело забраться.
func _take_items(totals: Dictionary) -> bool:
    var taken: Dictionary = {}
    var ok := true
    _lock += 1
    for item_id: String in totals:
        var amount: int = totals[item_id]
        if Inventory.remove_item(item_id, amount):
            taken[item_id] = amount
        else:
            ok = false
            break
    if not ok:
        for taken_id: String in taken:
            Inventory.add_item(taken_id, int(taken[taken_id]))
    _lock -= 1
    return ok


## Выдаёт предметы-награды. Что не вошло (например, нет места), откладываем
## и повторяем при следующем изменении инвентаря.
func _grant_items(items: Dictionary) -> void:
    _lock += 1
    for item_id: String in items:
        var amount: int = items[item_id]
        if amount > 0 and not Inventory.add_item(item_id, amount):
            _pending_items[item_id] = int(_pending_items.get(item_id, 0)) + amount
            push_warning("[StoryQuests] Не удалось выдать %s x%d, награда отложена" % [item_id, amount])
    _lock -= 1


func _retry_pending_items() -> void:
    if _pending_items.is_empty() or _lock > 0:
        return
    _lock += 1
    for item_id: String in _pending_items.keys():
        if Inventory.add_item(item_id, int(_pending_items[item_id])):
            _pending_items.erase(item_id)
    _lock -= 1


## Реакция на изменение инвентаря. Параметры необязательные: точная сигнатура
## сигнала inventory_changed нам не важна.
func _on_inventory_changed(_a = null, _b = null, _c = null) -> void:
    if _lock > 0:
        return
    _retry_pending_items()
    if _active_id == "":
        return
    var signature := _item_signature()
    if signature != _last_signature:
        _last_signature = signature
        progress_changed.emit(_active_id)
    _try_auto_advance()


## Снимок "предметного" прогресса текущего шага: сигнал progress_changed
## шлём только когда число нужных предметов реально изменилось.
func _item_signature() -> String:
    var step := _current_step()
    if step.is_empty():
        return ""
    var needs := _item_needs(step)
    var parts := PackedStringArray()
    for item_id: String in needs:
        var req := _required_count(needs[item_id])
        parts.append("%s=%d" % [item_id, mini(Inventory.get_count(item_id), req)])
    return ",".join(parts)

# ---------------------------------------------------------------------------
# Тексты
# ---------------------------------------------------------------------------

func _step_lines(step: Dictionary, prog: Array) -> PackedStringArray:
    var lines := PackedStringArray()
    var conds: Array = step["conditions"]
    var needs := _item_needs(step)
    var shown: Dictionary = {}
    for i in conds.size():
        var c: Dictionary = conds[i]
        var kind: String = c["kind"]
        if kind == "item":
            var item_id: String = c["item"]
            if shown.has(item_id):
                continue  # условия на один предмет показываем одной строкой
            shown[item_id] = true
            var req := _required_count(needs[item_id])
            var have := mini(Inventory.get_count(item_id), req)
            lines.append("%s: %d/%d" % [_item_name(item_id), have, req])
        elif kind == "kill":
            var need_kills: int = c["count"]
            var done_kills := mini(int(prog[i]), need_kills)
            lines.append("%s: %d/%d" % [_monster_name(c["monster"]), done_kills, need_kills])
        elif kind == "talk":
            var talked := mini(int(prog[i]), 1)
            lines.append("Поговорить с %s: %d/1" % [_npc_name_with(c["npc"]), talked])
    return lines


func _monster_name(monster_id: String) -> String:
    return str(MONSTER_NAMES.get(monster_id, monster_id))


func _item_name(item_id: String) -> String:
    return str(ITEM_NAMES.get(item_id, item_id))


func _npc_name(npc_id: String) -> String:
    return str(NPC_NAMES.get(npc_id, npc_id))


func _npc_name_with(npc_id: String) -> String:
    return str(NPC_NAMES_WITH.get(npc_id, npc_id))

# ---------------------------------------------------------------------------
# Данные: конструкторы
# ---------------------------------------------------------------------------

static func _mk_item(item_id: String, count: int, consume: bool = false) -> Dictionary:
    return {"kind": "item", "item": item_id, "count": count, "consume": consume}


static func _mk_kill(monster_id: String, count: int) -> Dictionary:
    return {"kind": "kill", "monster": monster_id, "count": count}


static func _mk_talk(npc_id: String) -> Dictionary:
    return {"kind": "talk", "npc": npc_id}


## Шаг. turn_in_npc пустой - при сборке задания подставится giver.
## Сдача нужна, если в шаге есть предметы с consume = true; report = true
## принудительно требует сдачи (доклад NPC) и без предметов.
static func _mk_step(conditions: Array, turn_in_npc: String = "", report: bool = false) -> Dictionary:
    var needs_turn_in := report
    for c: Dictionary in conditions:
        if c["kind"] == "item" and c["consume"]:
            needs_turn_in = true
    return {"conditions": conditions, "turn_in_npc": turn_in_npc, "turn_in": needs_turn_in}


static func _mk_reward(gold: int, xp: int, guild_points: int, items: Dictionary = {}) -> Dictionary:
    return {"gold": gold, "xp": xp, "guild_points": guild_points, "items": items}


static func _mk_quest(id: String, title: String, rank: String, giver: String,
        description: String, steps: Array, reward: Dictionary) -> Dictionary:
    for step: Dictionary in steps:
        if step["turn_in_npc"] == "":
            step["turn_in_npc"] = giver
    return {
        "id": id,
        "title": title,
        "rank": rank,
        "giver": giver,
        "description": description,
        "steps": steps,
        "reward": reward,
    }


## Нормализует запись из ExpandedQuestsData в формат системы:
## глубокая копия + пустой turn_in_npc шага подменяется giver'ом
## (то же правило, что в _mk_quest).
static func _normalize_quest(q: Dictionary) -> Dictionary:
    var out := q.duplicate(true)
    for step: Dictionary in out["steps"]:
        if str(step.get("turn_in_npc", "")) == "":
            step["turn_in_npc"] = out["giver"]
    return out


## Загружает параллельные квесты job/leg/sq из ExpandedQuestsData в _side.
func _build_side_quests() -> void:
    _side.clear()
    _side_index_by_id.clear()
    for q in ExpandedQuestsData.get_side_quests():
        _side.append(_normalize_quest(q))
    for i in _side.size():
        _side_index_by_id[_side[i]["id"]] = i

# ---------------------------------------------------------------------------
# Данные: сюжетная цепочка
# ---------------------------------------------------------------------------

func _build_quests() -> void:
    _quests.clear()

    # 1. Дом отца — ранг F, выдаёт староста Фёдор.
    #    Шаг 1: сдать Фёдору wood 6, berry 4 (забираются) + охотничий нож в сумке.
    #    Шаг 2: поговорить с Фёдором (рассказ о доме и книге).
    _quests.append(_mk_quest(
        "story_01", "Дом отца", "F", "elder",
        "Староста Фёдор десять лет хранил дом Марко — отца Антонио. Дом цел, "
        + "а запечатанная книга в нём впервые за десять лет начала светиться. "
        + "Собери припасы в лесу и купи у Тома охотничий нож.",
        [
            _mk_step([
                _mk_item("wood", 6, true),
                _mk_item("berry", 4, true),
                _mk_item("skinning_knife", 1),
            ]),
            _mk_step([_mk_talk("elder")]),
        ],
        _mk_reward(60, 40, 40, {"leather_cap": 1})
    ))

    # 2. Первая кровь — ранг F, выдаёт Эдвард.
    #    Убить shadow_hound 4 в охотничьих угодьях; сдать Эдварду leather 3
    #    и hound_meat 2 (забираются; добываются освежеванием туш).
    #    Награда сюжета: открывается spark_bolt (main слушает завершение).
    _quests.append(_mk_quest(
        "story_02", "Первая кровь", "F", "edward",
        "Теневые гончие из охотничьих угодий жмутся к Осколью. Эдвард, "
        + "запечатавший штрек по приказу Марко, просит проредить стаю "
        + "и принести кожу и мясо гончих.",
        [
            _mk_step([
                _mk_kill("shadow_hound", 4),
                _mk_item("leather", 3, true),
                _mk_item("hound_meat", 2, true),
            ]),
        ],
        _mk_reward(95, 75, 60, {"leather_vest": 1})
    ))

    # 3. Путь в шахту — ранг E, выдаёт Марта.
    #    Шаг 1: убить ash_crawler 3. Шаг 2: сдать Марте stone 5, ore 4
    #    (камень — из копаемого слоя 1 в шахте). Шаг 3: поговорить с Томом.
    #    Награда сюжета: открывается seal_light.
    _quests.append(_mk_quest(
        "story_03", "Путь в шахту", "E", "marta",
        "Пепельные ползуны перекрывают караванные тропы, а в шахте породу "
        + "спрессовало выбросом Печати: без кирки не пройти. Марта просит "
        + "пробить первый слой копаемого камня и принести пробы.",
        [
            _mk_step([_mk_kill("ash_crawler", 3)]),
            _mk_step([_mk_item("stone", 5, true), _mk_item("ore", 4, true)], "marta"),
            _mk_step([_mk_talk("tom")]),
        ],
        _mk_reward(160, 120, 90, {"iron_sword": 1})
    ))

    # 4. Клыки в сумерках — ранг E, выдаёт Эдвард.
    #    Убить gloam_stalker 5; сдать Эдварду leather 5, stalker_claw 2, crystal 2.
    _quests.append(_mk_quest(
        "story_04", "Клыки в сумерках", "E", "edward",
        "Сумеречные сталкеры охотятся на дозорных. Эдвард поручает их "
        + "истребить, а кожу, когти и кристаллы принести для оберегов гильдии.",
        [
            _mk_step([
                _mk_kill("gloam_stalker", 5),
                _mk_item("leather", 5, true),
                _mk_item("stalker_claw", 2, true),
                _mk_item("crystal", 2, true),
            ]),
        ],
        _mk_reward(230, 190, 110, {"iron_shield": 1})
    ))

    # 5. Глубина зовёт — ранг D, выдаёт Олег.
    #    Убить crystal_golem 3 в шахте; сдать Олегу crystal 4, ore 5
    #    (добыча — со 2-го уровня, за слоем копаемого камня 2).
    _quests.append(_mk_quest(
        "story_05", "Глубина зовёт", "D", "oleg",
        "В шахте ожили кристальные големы, а руда уходит всё глубже — её "
        + "тянет вниз якорь Печати. Олег, бывший рудокоп, просит расчистить "
        + "путь на второй уровень и принести пробы кристаллов и руды.",
        [
            _mk_step([
                _mk_kill("crystal_golem", 3),
                _mk_item("crystal", 4, true),
                _mk_item("ore", 5, true),
            ]),
        ],
        _mk_reward(380, 310, 180, {"chainmail": 1})
    ))

    # 6. Бригада Марко — ранг D, выдаёт Том.
    #    Шаг 1: убить dread_miner 4 на 3-м уровне; сдать Тому miner_lamp 2,
    #    gold_ore 1. Шаг 2: поговорить с Эдвардом.
    #    Награда сюжета: открывается flame_arc.
    _quests.append(_mk_quest(
        "story_06", "Бригада Марко", "D", "tom",
        "Жуткие шахтёры в глубинах — бывшие товарищи Марко по бригаде. "
        + "Том, единственный выживший, просит упокоить их и вернуть "
        + "шахтные лампы, а потом доложить Эдварду.",
        [
            _mk_step([
                _mk_kill("dread_miner", 4),
                _mk_item("miner_lamp", 2, true),
                _mk_item("gold_ore", 1, true),
            ]),
            _mk_step([_mk_talk("edward")]),
        ],
        _mk_reward(520, 440, 220, {"steel_axe": 1})
    ))

    # 7. Перед глубиной — ранг C, выдаёт Анна.
    #    Шаг 1: убить dread_miner 5 в Базальтовых разломах; сдать Анне
    #    herb 6, crystal 4, gold_ore 2. Шаг 2: поговорить с Фёдором.
    _quests.append(_mk_quest(
        "story_07", "Перед глубиной", "C", "anna",
        "Анна готовит зелья для похода в Базальтовые разломы: нужны травы, "
        + "кристаллы и золотая руда. А староста Фёдор нашёл в бумагах "
        + "Марко письмо о якоре Печати.",
        [
            _mk_step([
                _mk_kill("dread_miner", 5),
                _mk_item("herb", 6, true),
                _mk_item("crystal", 4, true),
                _mk_item("gold_ore", 2, true),
            ]),
            _mk_step([_mk_talk("elder")]),
        ],
        _mk_reward(900, 700, 450, {"steel_plate": 1})
    ))

    # 8. Золотое дно — ранг B, выдаёт Эдвард.
    #    Убить dread_miner 5 на 5-м уровне (за слоем камня 3); сдать
    #    Эдварду gold_ore 4 — осколки якоря Печати.
    #    Награда сюжета: открывается aegis_of_seal.
    _quests.append(_mk_quest(
        "story_08", "Золотое дно", "B", "edward",
        "Пятый уровень шахты — подземный якорь Кристальной Печати. "
        + "Золотая руда здесь — его осколки. Эдвард просит упокоить "
        + "стражей якоря и осмотреть его самого.",
        [
            _mk_step([
                _mk_kill("dread_miner", 5),
                _mk_item("gold_ore", 4, true),
            ]),
        ],
        _mk_reward(1400, 1000, 600, {"steel_helmet": 1})
    ))

    # 9. Стражи Разлома — ранг A, выдаёт Марта.
    #    Шаг 1: убить abyss_reaver 2 (стражи), сдать Марте gold_ore 6,
    #    crystal 8. Шаг 2: поговорить с Олегом (он выкует щит).
    _quests.append(_mk_quest(
        "story_09", "Стражи Разлома", "A", "marta",
        "Двое Жнецов сторожат Разлом. Марта собирает золото и кристаллы, "
        + "чтобы Олег выковал щит для решающего похода в Бездну.",
        [
            _mk_step([
                _mk_kill("abyss_reaver", 2),
                _mk_item("gold_ore", 6, true),
                _mk_item("crystal", 8, true),
            ]),
            _mk_step([_mk_talk("oleg")]),
        ],
        _mk_reward(2200, 1600, 1000, {"tower_shield": 1})
    ))

    # 10. Якорь Печати — ранг S, выдаёт Эдвард.
    #     Шаг 1: убить босса abyss_reaver на арене, вложить reaper_essence
    #     в якорь (предмет забирается). Шаги 2-4: разговоры с Томом,
    #     Фёдором и Эдвардом — финал истории.
    _quests.append(_mk_quest(
        "story_10", "Якорь Печати", "S", "edward",
        "Жнец Бездны держит Разлом открытым. Убить его мало: сущность "
        + "Жнеца нужно вложить в якорь на Золотом дне. Разлом закроется, "
        + "но магия Печати угаснет — и книга хранителей закроется навсегда.",
        [
            _mk_step([
                _mk_kill("abyss_reaver", 1),
                _mk_item("reaper_essence", 1, true),
            ]),
            _mk_step([_mk_talk("tom")]),
            _mk_step([_mk_talk("elder")]),
            _mk_step([_mk_talk("edward")]),
        ],
        _mk_reward(4000, 2800, 1500, {"gold_ore": 10})
    ))

    # 11–16. Акт II–III (сценарий Gemini, части 1–3): продолжение цепочки
    # после story_10, все ранга S. Данные — из ExpandedQuestsData.
    for sq in ExpandedQuestsData.get_story_quests():
        _quests.append(_normalize_quest(sq))

    _index_by_id.clear()
    for i in _quests.size():
        _index_by_id[_quests[i]["id"]] = i

    # Параллельные квесты (job/leg/sq) — в отдельный список _side.
    _build_side_quests()
