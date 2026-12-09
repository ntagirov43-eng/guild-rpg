# Окно станций StationWindow — Gemini, 2026-12-07

Источник: https://share.gemini.google/SQyQj2UILqSN (запрос пользователя:
«Вот эту хуйню поменять также на похожее на это в торговле как у
Марты должно быть это тоже» + 2 скриншота). Это НЕ Этап 3.
Файл сохранён: `station_window_gemini.gd` (новый
`scripts/station_window.gd`).

## Что делает пак

Единое окно `StationWindow` (CanvasLayer, 460×640) в стиле торговли
Марты — тёмно-угольная панель, золотая рамка, шапка, «Закрыть»,
2 вкладки, вертикальные карточки с иконкой в рамке, замком,
«У вас: N» и золотой кнопкой; горизонтальный скролл и обрезка
текста убраны. Три режима: CRAFT (алхимия/верстак), SPELLBOOK
(книга заклинаний), RESIDENT (панель жителя; 2-я вкладка —
готовые рецепты, нижняя золотая кнопка «Попросить сделать»).
Хуки в main.gd: поле `_station_window`, 5 функций
(`_ensure_station_window`, `_open_station_window`,
`_station_display_name`, `_open_resident_window`,
`_resident_display_name`) + строка в `_any_window_open()`.

## ПРОВЕРКА (Muse, 2026-12-07 15:26) — 6 жёстких ошибок + вилка

### Жёсткие ошибки (как есть не запустится / сломается)
1. **GamePause.set_paused не существует.** Живой GamePause
   (autoload claude/game_pause.gd): push_window / pop_window /
   is_blocked / top_window / open_menu. `set_paused(true)` в
   `_open_window` и `set_paused(false)` в `_notification` —
   ошибка при открытии. Чинить на push_window("station_window")
   / pop_window.
2. **Spells API выдуман.** Живой Spells (autoload
   scripts/spells.gd): `SPELLS` dict {title, mp_cost, ...},
   `unlocked_spells()`, `active_slots()`, MAX_SLOTS 3. Нет
   `ALL_SPELLS`, `get_level(sid)`, `get_spell(sid)`. У заклинаний
   НЕТ уровней и цены в золоте — есть открытие по сюжету и
   слоты (живой `_spellbook_actions`, main 4266: emit(idx, id)
   или emit(idx, "") для снятия). «Ур. N» и «Стоимость: N золота»
   — неверная модель; цена — мана (mp_cost).
3. **CraftingStations: неверные имена и арность.** Живые:
   `recipes_for_station(station) -> Array[String]` (не
   get_station_recipes), `RECIPES` const {station, ingredients,
   result, count, effect} — НЕТ ключей name/desc/icon;
   `can_craft(recipe_id, station, inventory)` и
   `craft(recipe_id, station, inventory)` — ТРИ аргумента,
   Gemini зовёт с двумя → ошибка. `can_craft` возвращает
   {ok, reason} / {ok, reason, missing} — НЕТ ключа "cost";
   `craft` возвращает {ok, result_id, count, reason} — НЕТ
   "msg". `get_recipe()` не существует — брать
   `CraftingStations.RECIPES[recipe_id]`.
4. **Inventory: золота и get_item_count нет.** Живой Inventory
   (autoload InventorySystem): add_item / remove_item /
   get_count / get_item_info / get_bag. НЕТ get_gold, add_gold,
   get_item_count. Золото живёт в main.gd (`gold` + события
   gold_changed / gold_change_requested). `Inventory.get_gold()`,
   `Inventory.add_gold(-price)`, `Inventory.get_item_count()` —
   все три упадут. Чинить: get_count + Events.gold_change_requested
   или main.gold.
5. **Data.icon_for возвращает String** (путь или ""), а
   `_make_icon(tex: Texture2D)` ждёт текстуру → ошибка типа.
   Чинить: load() пути, заглушка при "".
6. **Events.spell_equip_requested — 2 аргумента.**
   Живой сигнал (events.gd:330):
   `spell_equip_requested(slot_index: int, spell_id: String)`.
   Gemini делает emit(sid) с одним → ошибка. Нужен слот
   (живая логика свободных слотов — в _spellbook_actions).

### Дефекты логики
7. **RESIDENT: кнопка «Попросить сделать» мёртвая.**
   `open_resident` никогда не заполняет `_recipe_pairs`
   (всегда []), поэтому вкладка «Готовые рецепты» всегда 0,
   а `_on_gold_pressed` всегда отвечает «Нет готовых рецептов».
   Рецепты жителя надо загружать (или убрать кнопку/вкладку).
8. **Услуги жителя — заглушка.** `_get_resident_services`
   возвращает выдуманные [potion 50, bread 20, torch 15];
   имена — `capitalize()` по-английски («Potion»). Живые панели
   жителей — main.gd:2859 через hud.open_npc_panel +
   NpcIdentity; услуги надо брать из живых данных жителей/
   торговцев (Merchants), а не из заглушки.
9. **5 функций main.gd «заменить целиком» — не существуют.**
   Живые открыватели: `_open_home_station(kind)` (main 4232) и
   `_open_spellbook()` (4259) — оба через hud.open_npc_panel;
   жители — main 2859. Функции надо ДОБАВИТЬ и переключить
   вызовы (2843–2848), а не заменить.

### Мелочи
- `_show_toast` — только print(); живой тост — main.show_message.
- `_cost_text` показывает сырые id («herb 2/3 ✓»); живой
  `_craft_cost_text` — с именами предметов.
- 🔒 и ✓ допустимы: живой rpg_menu.gd:597 уже использует
  «✓ / ● / 🔒».
- Кнопки — свой `_make_gold_button` (плоское золото), НЕ
  GuildCardUI и НЕ JellyUI: после глянцевого пака будет
  отличаться от остальных. При внедрении — на
  GuildCardUI.make_gold_button / make_dark_button.
- Слой CanvasLayer 10: порядок с HUD/диалогами проверить при
  внедрении.

## ВИЛКА — решить до внедрения
GUI-агент ПРЯМО СЕЙЧАС переводит те же панели (алхимия,
верстак, книга, жители) на карточки GuildCardUI внутри
hud.open_npc_panel (hud.gd уже использует GuildCardUI:
104, 120, 200, 223, 435, 480). StationWindow — конкурирующая
реализация тех же панелей отдельным окном. Варианты:
A) StationWindow отдельным окном — панели GUI-агента
   выбрасываются, станции/книга/жители идут через него;
B) оставить панели GUI-агента — StationWindow не внедрять
   (или взять из него только идею вкладок/карточек).
Внедрять ТОЛЬКО после сдачи GUI-пака и решения вилки.

## ОЧЕРЕДЬ
После GUI-пака (вместе с решением вилки), до/после глянца —
глянец правит те же кнопки, порядок уточнить при сдаче GUI.
