# Gemini «часть 2» — ворота, большие дома, перевалы (2026-12-07 11:38, ссылка TQ8FPk7542VE)

Полный текст — в handoff браузера 2026-12-07 11:39 (чат main). Запрос пользователя в том чате:
«Так теперь только коды без лишнего улучшь и проверь изъяны баги недостатки анхард делогизм
и выведи код сверив с отправленными данными и файлами».

Содержание:
1. **scripts/zone_gates.gd** (новый, ZoneGateSystem, data-driven GATE_RULES, Events:
   zone_transition_requested/approved/blocked, story_quests_synced).
   Правила: ash_wastes (ранг F=1? min_rank 1, story_01, req pickaxe_wood — НО hint про torch,
   ПРОТИВОРЕЧИЕ в самом тексте), gloam_approach (1, story_01), gloamwood (2, story_02, lantern),
   abyss_approach (2, story_02), abyssal_depths (3, story_03, ward_amulet),
   mine_depth_1 (1, story_01, pickaxe_wood), mine_depth_2 (2, story_04, pickaxe_stone),
   mine_depth_3 (3, story_05, pickaxe_copper), mine_depth_4 (3, story_06, pickaxe_iron),
   mine_depth_5 (4, story_07, pickaxe_steel). meadow/forest/cave_entrance/ash_approach — min_rank 0.
2. **Дома 18×14, гильдия 24×18**: все 7 жилых интерьеров 12×10 → 18×14 (выход (8,13),
   спавн (8,11)), гильдия → 24×18 (выход (11,17), спавн (11,15)). Дома в village визуально
   ×1.25 (HOUSE_VISUAL_SCALE / BUILDING_VISUAL_SCALE, без ломки сетки дверей).
   Мебель: стол (8,6), стулья (6,6)/(10,6) — разведены на ±2 из-за коллизии стола 58×26 px;
   станции Антонио: workbench (14,2), alchemy (15,5), spellbook_stand (16,8); кровать (2,2),
   сундук (2,11), камин (8,1). Гильдия: стол (11,8), стулья (9,8)/(13,8)/(11,6)/(11,10),
   доска (2,2), сундук (2,15), камин (11,1), полка (20,2).
3. **3 буферных перевала 96×72** между боевыми биомами: ash_approach, gloam_approach,
   abyss_approach (без монстров). Всего 26 зон вместо 23. 178 узлов DEPOSITS без изменений.
4. **Исправленные версии** jelly_ui.gd (конфликт idle_breathe vs нажатие, падения на freed
   кнопках — is_instance_valid, detach), recovery_system.gd (анхард спавна через
   set_recovery_target/set_recovery_target_from_config, защита от ложного срабатывания
   при старте: max_hp>0, не при загрузке/паузе), interior_backdrop.gd (динамическое
   определение интерьеров по суффиксу + overrides, INTERIOR_OBJECTS манифест).

**ВАЖНО — расхождения с живой игрой, НЕ копировать вслепую:**
- Зоны meadow, cave_entrance, gloamwood, abyssal_depths, mine_depth_1, mine_depth_2
  В ЖИВОЙ ИГРЕ НЕ СУЩЕСТВУЮТ. Живые: forest, forest_2, forest_3, hound_forest, ash_wastes,
  gloam_grove, abyss_rift, mine, mine_depths, mine_depth_3/4/5 (всего 23).
- Интерьеры blacksmith/merchant/healer/hunter_house_interior, tavern_interior,
  guild_hall_interior — живые id другие (house_interior, hero_house_interior,
  guild_interior, elder_house и т.д.). Сверить с живым кодом и адаптировать.
- Предметы torch, lantern, ward_amulet, pickaxe_wood/stone/copper/iron/steel — сверить
  с живым реестром (есть torch_resin, lantern_miner; кирки — проверить id).
- ash_wastes: req_item pickaxe_wood противоречит hint про torch — решить по живой игре.
- GATE_REASON_TO_STORY показан только с ключами 0–3.
- Пост Фёдора village (72,58) — уже в живой игре, не новшество.
- ASSUMED Gemini: BRIEF vf9dbb1; сигналы zone_transition_*, story_quests_synced,
  player_defeated, player_hp_changed, player_recovery_* — добавить в Events при внедрении.
