# Gemini «Этап 2» — Сильные монстры (2026-12-07 12:21, ссылка zsIWQe5AfvY4)

Полный текст — в handoff браузера 2026-12-07 12:23. Файлы Gemini сохранены:
gemini/monster_hardcore_data_gemini.gd, gemini/boss_abyss_controller_gemini.gd.

Содержание: усиленные статы 6 видов (гончая 75/15, ползун 95/18 + панцирь,
сталкер 150/26, голем 260/36, рудокоп 340/44 +10% за ярус 3–5, жнец 460/56;
босс 1200/64), уникальные спец-атаки с замахом ≥0.5 с и телеграфами (линия/конус/
круг/круг в точку), элитки 0.20 (HP ×1.65, урон ×1.35, защита +20, ×2 золото/опыт,
гарантированный трофей, детерминированный бросок по zone|spawn|day), босс 3 фазы
(100/65/30%, кольцо, вспышка, тройной рывок + передышка 1.4 с, катаклизм),
полные таблицы лута + золота. Правки в 5 файлах: events.gd (boss_phase_changed),
monster_ai_claude.gd (State.WINDUP + спец-атаки), monster_visual_claude.gd
(_TelegraphDraw, аура элиток, тинты), monster.gd (тактики, элитки, босс),
main.gd (_spawn_monster через build_spawn_stats, on_monster_killed через
roll_loot/roll_gold). SAVE_VERSION остаётся 6.

**ФЛАГИ ПРОВЕРКИ (найдены Muse 2026-12-07 12:24, до внедрения):**
1. Блоки monster.gd «Было» написаны НЕ против результата Этапа 1 Gemini:
   там `_combat: CombatDamage = CombatDamage.new()`, `get_monster_profile()`,
   `step_knockback()`, `HERO_KNOCKBACK_FORCE` — в файле Этапа 1 ничего этого НЕТ
   (там `_ensure_combat()`, `update_knockback()`, `KNOCKBACK_FORCE`, профиля
   только как MONSTER_PROFILES без геттера). В живом monster.gd сейчас вообще
   нет _combat — Этап 1 ещё не внедрён. Адаптировать блоки под то, что реально
   приземлится из Этапа 1.
2. events.gd: сигнала status_applied в живом коде НЕТ (и hero_stamina_changed
   тоже пока нет — Этап 1 в работе). boss_phase_changed добавлять как новый
   сигнал, а не как правку существующей строки.
3. СОВПАЛО с живым кодом: _spawn_monster (2323–2329), on_monster_killed
   (TROPHY_LOOT/roll_loot/monster_gold), enum State MonsterAI, _build_nodes
   MonsterVisual. Все 6 предметов лута существуют в data.gd (golem_core,
   miner_lamp, reaper_essence, greater_potion, hound_fang, torch_resin).
4. Баланс: статы выросли в ~1.7 раза от живых (гончая 45→75, жнец 290→460),
   золото и опыт тоже выросли — проверить экономику (квесты, ранги, цены)
   после внедрения, чтобы не сломать прогрессию.
5. Этап 2 ЗАМЕНЯЕТ старый лут: roll_loot/roll_gold вместо monster_stats +
   TROPHY_LOOT — проверить, что трофеи вида (TROPHY_LOOT в main.gd) не теряются
   и не дублируются с новыми таблицами; шкуры/мясо остаются в Skinning.

**Перед Этапом 3** Gemini просит подтвердить замену дерева 3×36 → 4×25
и приложить scripts/skill_tree.gd и scripts/rpg_menu.gd. Решение пользователя
пока не принято (открытый вопрос №3 Этапа 0).
