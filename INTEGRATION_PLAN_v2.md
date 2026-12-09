# План встройки: карта v2 (23 зоны) + торговцы + староста

Составлен 2026-12-06 вечером, пока ждём ответа Gemini по блоку из 7 пунктов.
Оба пакета ПРОВЕРЕНЫ движком и ждут только слова пользователя. В живую игру пока не внесено ничего.

## Что встраивается

- **Карта v2** (`gemini/map_layout_gemini_share_v2.gd.txt`, `gemini/deposits_gemini_share_v2.gd.txt`):
  23 зоны — восток village → forest → forest_2 → forest_3 → hound_forest → ash_wastes → gloam_grove → abyss_rift;
  север village → north_forest_1 → north_forest_2 → mine → mine_depths → mine_depth_3 → mine_depth_4 → mine_depth_5.
  84 клетки dig_stone (слои 12 / 45 / 27), рудных узлов 36 (было 49), всего узлов 176.
  Проверка: компиляция чистая, порталы 14/14, после снятия dig_stone пол связан везде, зафиксированные точки 32/32 на месте.
- **Торговцы** (`gemini/merchants_gemini.gd`): Олег — оружие, Борис — броня, Том — инструменты,
  Марта — ресурсы, Анна — расходники, Эдвард — только скупка, староста — не торгует.
  Проверка: компиляция чистая, все 54 предмета есть, все 41 цена совпала, механика 12/14.
- **Староста** как житель: дом (74,52), дверь (76,56), пост (72,58), интерьер elder_house.

## Что НЕ входит (ждём отдельно)

- Блок из 7 пунктов (освежевание, Антонио и домашние станции, заклинания, сценарий, добыча в глубинах, настройки) — ответа Gemini ещё нет.
- Исправление интерьеров (клетка стола (5,2) в 5 домах) — просьба у пользователя, в карту v2 не внесена.
- Зачарование, левитация монстров, набор кирок — конверты у пользователя, ответов нет.

## Открытое решение (одно)

**Имя старосты — Фёдор.** Предложил Gemini, пользователем не утверждено. Без имени нельзя зарегистрировать NPC
(имя показывается в диалогах и над головой). Если имя другое — сказать до встройки.

## Порядок встройки

### 0. Бэкап
Полная копия проекта в `~/workspace/guild-rpg-backup-pre-v2map.zip` (без `.godot/`, `build/`).

### 1. Файлы карты
- В `gemini/map_layout_biomes_gemini.gd`: ZONE_SIZES и ROAD_RECTS — из v2 целиком;
  OBJECTS — изменённые зоны из v2, village и все интерьеры — из v1 (побайтово равны);
  в `ash_wastes` заменить тип западного портала: `portal_forest` → `portal_hound_forest`, клетка та же (0,35).
  NPC_ROUTES не трогать.
- В `scripts/data.gd`: DEPOSITS — из v2 целиком.

### 2. `scripts/main.gd` — зоны и порталы
- `ZONE_SIZES`: добавить 8 зон по 96×72: forest_2, forest_3, hound_forest, north_forest_1, north_forest_2,
  mine_depth_3, mine_depth_4, mine_depth_5. (В файле карты ZONE_SIZES тоже из v2 — держать синхронно.)
- `LAYOUT_KEYS`: новые зоны — ключ равен id зоны; добавить `"elder_house": "elder_house_interior"`.
- `ZONE_TITLES`: forest «Опушка Осколья», forest_2 «Тихая дубрава», forest_3 «Дальний бор»,
  hound_forest «Охотничьи угодья», north_forest_1 «Северная роща», north_forest_2 «Предгорья шахты»,
  mine_depth_3 «Заброшенные штреки», mine_depth_4 «Базальтовые разломы», mine_depth_5 «Золотое дно»,
  elder_house «Дом старосты».
- `CAVE_ZONES`: добавить mine_depth_3, mine_depth_4, mine_depth_5.
- `PORTAL_LINKS` — новые и изменённые (формат `"зона:тип"`: [зона, клетка прибытия]):
  - восток: `forest:portal_forest_2` → forest_2 (2,35); `forest_2:portal_forest` → forest (93,35);
    `forest_2:portal_forest_3` → forest_3 (2,35); `forest_3:portal_forest_2` → forest_2 (93,35);
    `forest_3:portal_hound_forest` → hound_forest (2,35); `hound_forest:portal_forest_3` → forest_3 (93,35);
    `hound_forest:portal_ash_wastes` → ash_wastes (2,35); `ash_wastes:portal_hound_forest` → hound_forest (93,35)
    (замена старой `ash_wastes:portal_forest`).
  - север: `village:portal_mine` → north_forest_1 (47,69) — ИЗМЕНЕНО, было mine (47,69);
    `north_forest_1:portal_village` → village (47,2); `north_forest_1:portal_north_forest_2` → north_forest_2 (47,69);
    `north_forest_2:portal_north_forest_1` → north_forest_1 (47,2); `north_forest_2:portal_mine` → mine (47,69);
    `mine:portal_north_forest_2` → north_forest_2 (47,2);
    `mine_depths:portal_mine_depth_3` → mine_depth_3 (47,69); `mine_depth_3:portal_mine_depths` → mine_depths (47,2);
    `mine_depth_3:portal_mine_depth_4` → mine_depth_4 (47,69); `mine_depth_4:portal_mine_depth_3` → mine_depth_3 (47,2);
    `mine_depth_4:portal_mine_depth_5` → mine_depth_5 (47,69); `mine_depth_5:portal_mine_depth_4` → mine_depth_4 (47,2).
    Старые `mine:portal_mine_depths` и `mine_depths:portal_mine` не меняются.
  - староста: `village:door_elder_house` → elder_house (5,7); `elder_house:door_exit` → village (76,58).
- `PORTAL_TITLES`: подписи для новых типов порталов (forest_2/forest_3/hound_forest/north_forest_1/north_forest_2/
  mine_depth_3/mine_depth_4/mine_depth_5) и для `door_elder_house`.

### 3. `dig_stone` — новый объект
- В `_build_zone_objects`: тип `dig_stone` — коллизия 32×32, клетка непроходима, пока не разбита.
- Уровень кирки по зоне и координатам (таблица из карты):
  слой 1 (деревянная кирка): mine — 9 клеток, mine_depths — 3 (восточный карман);
  слой 2 (железная): mine_depths — 9, mine_depth_3 — 24, mine_depth_4 — 12;
  слой 3 (стальная): mine_depth_4 — 12, mine_depth_5 — 15.
- Разбитые клетки хранить в ZoneState по паре зона+клетка, чтобы пробитые ходы оставались открытыми.
- Действие копания — через механику сбора с киркой (та же, что узлы). Выпадение из клетки:
  камень — всегда; шанс руды по уровню — решить при встройке (если к тому времени придёт система добычи
  из блока 7 пунктов — по ней; если нет — только камень, без руды).
- Важно: спуски вниз заперты dig_stone (mine → mine_depths, mine_depths → 3, 3 → 4, 4 → 5) —
  без кирки нужного слоя вниз не пройти; это задумано картой, не баг.

### 4. Староста как житель
- NPC: id `elder`, имя — после утверждения (предложено Фёдор), уличный пост village (72,58),
  дом elder_house; ResidentLife: sleep/seat/work — elder_house@2,2 / @5,2 / @5,2.
- Зависимость: рабочая клетка (5,2) в его доме сейчас недостижима (дефект интерьеров) —
  либо дождаться исправления интерьеров от Gemini, либо при встройке применить ту же правку
  (ряд стол+стулья с y=3 на y=4) во всех 5 домах сразу.
- Диалогов у старосты пока нет — второй проход сценариста с ролями ещё открыт.

### 5. Торговцы
- Файл `gemini/merchants_gemini.gd` → `scripts/merchants.gd`; Autoload `Merchants` в `project.godot`
  после `Saves` (порядок: Events, Progress, Saves, Merchants, Inventory — Merchants использует Inventory).
- Адаптация 3 строки (дефект файла, чинится при встройке, без повторного запроса):
  `item_bought` и `item_sold` — с 4 аргументов на 3: (merchant_id, item_id, price);
  `trade_rejected` — с 1 аргумента на 3: (merchant_id, item_id, reason).
  Сигнатуры настоящей шины: `scripts/events.gd`, строки 112–127.
- В `main.gd`: вызвать `Merchants.setup()` с геттером/сеттером золота и геттером ранга
  (`int(guild_system.current_rank)`, 0..6); сохранять/загружать `Merchants.save_data()/load_data()`
  под новым ключом сейва `merchants` (старый `economy` с shop_bought/buyback_used/donations оставить
  для совместимости старых сейвов v6).
- Торговля: `open_trade_window()` — брать ассортимент из `Merchants.get_shop_items(merchant_id)`;
  каждый житель открывает торговлю со своим id (Олег, Борис, Том, Марта, Анна; Эдвард — только скупка;
  староста — диалог, не торговля). Старый код витрины Марты (`get_shop_gear`/`get_shop_resources`/
  `shop_bought`) — убрать после проверки, что сейвы v6 грузятся.
- Совместимость: стальная кирка теперь продаётся с ранга D (было B по паспорту) — это решение из конверта,
  оно же нужно для слоёв dig_stone 3 (mine_depth_4/5). Железная кирка — с E.

### 6. Проверка после встройки
- Валидатор 137/0, автотесты 339/339, старт главной сцены без ошибок.
- BFS-прогон по 23 зонам из кандидата (уже есть скрипт проверки — прогнать на встроенном проекте).
- Проба торговли 14/14 (как при проверке merchants) + проба dig_stone: спуск заперт без кирки,
  открывается после копания, пробитый ход сохраняется после перезахода.
- Скриншоты: буферные леса, уровни 3–5 шахты, окно торговли у Олега и у Марты.
- Старые сейвы v6: загрузить контрольный сейв (золото 777) — должен открыться без ошибок.
- APK — только когда скажет пользователь.

## Риски
- `PORTAL_LINKS` в main.gd — самая большая ручная правка (14 связок); ошибка в одной строке отрежет цепочку.
  Страхуется BFS-прогоном из пункта 6.
- dig_stone без системы добычи из блока 7 пунктов даст только камень — приемлемо как временный вариант,
  но решать до встройки, а не после.
- Имя старосты — единственный открытый вопрос перед стартом встройки.
