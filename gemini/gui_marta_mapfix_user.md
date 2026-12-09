# Gemini «GUI как у Марты + расширение карты», часть 1 из 2 (2026-12-07 14:30, ссылка 6sK00WEIincA)

НЕ Этап 3. Запрос пользователя: «поменять стиль GUI как здесь (окно Марты) и в
менюшках (стол Антонио и т.п.), дай скрипт, и карту поменяй: добавь вправо и
влево по 3–4 зоны новые и одну новую деревню». Файлы: gemini/guild_card_ui_gemini.gd
(18 КБ), gemini/hud_gemini.gd (32 КБ). Полный текст — в handoff браузера 14:31.

Содержание части 1: новый scripts/guild_card_ui.gd (единый стиль карточек
«как у Марты»: тёмный обсидиан + золотая рамка, иконки, зелёные статы, чипы,
золотые желейные кнопки) + ПОЛНАЯ замена scripts/hud.gd (стол, верстак, книга
заклинаний, панели NPC, заточка, профиль, верхняя панель; скролл и обрезка
убраны). Часть 2 (world_expansion_pack.gd: 4 зоны влево с новой деревней
«Каменный Брод» + 3 зоны вправо за Разломом) НЕ пришла — Gemini ждёт «часть 2».

**ФЛАГИ ПРОВЕРКИ (Muse, 2026-12-07 14:32, до внедрения):**
1. Gemini hud.gd КОРОЧЕ живого (32 КБ против 44 КБ) и в нём НЕТ: _fill_inventory,
   _on_select, _update_detail (детали инвентаря), _on_stamina_changed,
   _on_status_applied, _refresh_combat, _label, _icon_row. Вместо
   update_status_labels(labels: Array[String]) — update_statuses(text: String).
   Проверить все connect'ы Events в _ready и все вызовы hud.* из main.gd
   (main вызывает hud.refresh ×45, open_npc_panel ×3, show_story_dialogue,
   open_trade/board/enchant, update_hp, show_zone_banner, show_message...).
   Целиком заменять hud.gd НЕЛЬЗЯ без построчной сверки — стиль переносить
   в живой hud.gd, а не наоборот.
2. JellyUI.attach_button(btn, &"gold", false) — ТРИ аргумента; живая сигнатура
   attach_button(btn, preset_name := "indigo") — ДВА. Вызов Gemini даст
   ошибку. Адаптировать под живую сигнатуру.
3. GuildData (data.gd) и CraftingStations есть; класс Spells как class_name
   НЕ найден — проверить, как guild_card_ui.gd обращается к заклинаниям
   (автолоад? preload?).
4. Карта, часть 2: 7 новых зон + деревня «Каменный Брод» ПРОТИВОРЕЧИТ чистому
   плану Этапа 0 (ровно 4 новые зоны: west_marsh, west_ruins, south_hills,
   south_quarry). Название деревни — выдумка Gemini. Когда придёт часть 2 —
   спросить пользователя, прежде чем внедрять расширение карты.
5. ОЧЕРЕДЬ: агент по сну/предметам/карте (e4bab502) ещё работает — этот пак
   внедрять ТОЛЬКО после его сдачи, чтобы не было параллельных правок UI.
